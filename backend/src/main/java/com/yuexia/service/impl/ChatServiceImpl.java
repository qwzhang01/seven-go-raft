package com.yuexia.service.impl;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.yuexia.dto.llm.LlmMessage;
import com.yuexia.entity.*;
import com.yuexia.entity.Character;
import com.yuexia.exception.BusinessException;
import com.yuexia.exception.ErrorCode;
import com.yuexia.mapper.ChatMessageMapper;
import com.yuexia.mapper.ChatSessionMapper;
import com.yuexia.mapper.UserMapper;
import com.yuexia.service.*;
import com.yuexia.util.MessageParser;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.data.redis.core.StringRedisTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;
import java.util.concurrent.TimeUnit;

@Slf4j
@Service
@RequiredArgsConstructor
public class ChatServiceImpl implements ChatService {

    private final ChatSessionMapper sessionMapper;
    private final ChatMessageMapper messageMapper;
    private final UserMapper userMapper;
    private final CharacterService characterService;
    private final LlmService llmService;
    private final MemoryService memoryService;
    private final SystemPromptService systemPromptService;
    private final StringRedisTemplate redisTemplate;

    @Value("${app.chat.context-window-rounds:20}")
    private int contextWindowRounds;

    @Value("${app.chat.free-daily-limit:30}")
    private int freeDailyLimit;

    private static final String DAILY_MSG_PREFIX = "daily_msg:";

    @Override
    public ChatMessage sendMessage(Long userId, Long characterId, String content) {
        // 1. 查用户
        User user = userMapper.selectById(userId);
        if (user == null) {
            throw new BusinessException(ErrorCode.USER_NOT_FOUND, "用户不存在");
        }
        boolean isPaid = "MONTHLY".equals(user.getSubscriptionType())
                || "QUARTERLY".equals(user.getSubscriptionType());

        // H6: 使用 Redis INCR 原子操作进行配额检查和递增（防止竞态条件）
        String today = LocalDate.now().toString();
        String dailyMsgKey = DAILY_MSG_PREFIX + userId + ":" + today;
        if (!isPaid) {
            Long currentCount = redisTemplate.opsForValue().increment(dailyMsgKey);
            if (currentCount != null && currentCount == 1) {
                // 首次写入，设置过期时间为 2 天（跨天安全）
                redisTemplate.expire(dailyMsgKey, 2, TimeUnit.DAYS);
            }
            if (currentCount != null && currentCount > freeDailyLimit) {
                throw new BusinessException(ErrorCode.FREE_MESSAGE_LIMIT_REACHED,
                        "今日免费消息已达上限，开通月卡即可无限畅聊");
            }
        }

        // 2. 查角色
        Character character = characterService.getById(characterId);
        if (character == null) {
            throw new BusinessException(ErrorCode.CHARACTER_NOT_FOUND, "角色不存在");
        }

        // H7: 将 LLM 调用移出事务，拆分为「事务内保存用户消息」+「事务外 LLM 调用」+「事务内保存 AI 回复」
        // Phase 1: 事务内 — 保存用户消息 + 获取/创建会话
        SendMessageContext ctx = saveUserMessageInTx(userId, characterId, content, isPaid);

        // Phase 2: 事务外 — 调用 LLM（耗时操作）
        List<LlmMessage> messageList = buildLlmMessageList(ctx.session(), content);
        String renderedSystemPrompt = systemPromptService.renderPrompt(characterId, userId);
        String aiContent = llmService.chat(renderedSystemPrompt, messageList, isPaid);
        log.info("Chat LLM response: userId={}, characterId={}, historyRounds={}, msgListSize={}",
                userId, characterId, contextWindowRounds, messageList.size());

        // Phase 3: 事务内 — 保存 AI 回复 + 更新会话/用户计数
        return saveAiReplyInTx(ctx.session(), aiContent, userId, user, isPaid);
    }

    /**
     * H7: 事务内保存用户消息、获取/创建会话
     */
    @Transactional
    public SendMessageContext saveUserMessageInTx(Long userId, Long characterId, String content, boolean isPaid) {
        // L4: 查找已有会话（未删除）— 移除 LIMIT 1，若有多条记录则由 MyBatis-Plus 抛出 TooManyResultsException
        ChatSession session = sessionMapper.selectOne(
                new LambdaQueryWrapper<ChatSession>()
                        .eq(ChatSession::getUserId, userId)
                        .eq(ChatSession::getCharacterId, characterId)
                        .eq(ChatSession::getIsDeleted, false)
        );
        if (session == null) {
            session = ChatSession.builder()
                    .userId(userId)
                    .characterId(characterId)
                    .lastMessageAt(LocalDateTime.now())
                    .isDeleted(false)
                    .unreadCount(0)
                    .messageCount(0)
                    .isFirstChat(true)
                    .canEstablishRelation(false)
                    .build();
            sessionMapper.insert(session);
        }

        // 保存用户消息
        ChatMessage userMsg = ChatMessage.builder()
                .sessionId(session.getId())
                .role("USER")
                .content(content)
                .build();
        messageMapper.insert(userMsg);

        // 更新会话消息计数
        session.setMessageCount((session.getMessageCount() != null ? session.getMessageCount() : 0) + 1);

        // 判断是否满足建立关系条件（5轮=10条消息）
        if (session.getMessageCount() >= 10) {
            session.setCanEstablishRelation(true);
        }

        // 用户发送消息后，未读计数清零
        session.setUnreadCount(0);
        sessionMapper.updateById(session);

        return new SendMessageContext(session);
    }

    /**
     * H7: 事务内保存 AI 回复、更新会话和用户计数
     */
    @Transactional
    public ChatMessage saveAiReplyInTx(ChatSession session, String aiContent, Long userId, User user, boolean isPaid) {
        // 保存 AI 回复（多段拆分）
        List<MessageParser.ParsedSegment> segments = MessageParser.parse(aiContent);
        ChatMessage aiMsg = null;
        for (int i = 0; i < segments.size(); i++) {
            MessageParser.ParsedSegment seg = segments.get(i);
            ChatMessage msg = ChatMessage.builder()
                    .sessionId(session.getId())
                    .role("ASSISTANT")
                    .content(seg.getContent())
                    .isAction(seg.isAction())
                    .build();
            messageMapper.insert(msg);
            if (aiMsg == null) {
                aiMsg = msg;
            } else if (!seg.isAction() && aiMsg.getIsAction()) {
                aiMsg = msg;
            }
        }
        // 兜底：如果解析后没有消息
        if (aiMsg == null) {
            aiMsg = ChatMessage.builder()
                    .sessionId(session.getId())
                    .role("ASSISTANT")
                    .content(aiContent)
                    .isAction(false)
                    .build();
            messageMapper.insert(aiMsg);
        }

        // 更新会话
        session.setLastMessageAt(LocalDateTime.now());
        int aiSegmentCount = segments.size() > 0 ? segments.size() : 1;
        session.setMessageCount((session.getMessageCount() != null ? session.getMessageCount() : 0) + aiSegmentCount);
        session.setUnreadCount((session.getUnreadCount() != null ? session.getUnreadCount() : 0) + 1);
        sessionMapper.updateById(session);

        // 同步更新 DB 中的用户消息计数（Redis 是主计数，DB 是 fallback）
        user.setTodayMessageCount(user.getTodayMessageCount() + 1);
        userMapper.updateById(user);

        return aiMsg;
    }

    /**
     * 构建 LLM 消息列表（事务外调用）
     */
    private List<LlmMessage> buildLlmMessageList(ChatSession session, String currentContent) {
        int pageSize = contextWindowRounds * 2;
        Page<ChatMessage> historyPage = messageMapper.selectPage(
                new Page<>(1, pageSize),
                new LambdaQueryWrapper<ChatMessage>()
                        .eq(ChatMessage::getSessionId, session.getId())
                        .orderByDesc(ChatMessage::getCreatedAt)
        );
        List<ChatMessage> recentMessages = historyPage.getRecords();

        List<LlmMessage> messageList = new ArrayList<>();
        for (int i = recentMessages.size() - 1; i >= 0; i--) {
            ChatMessage msg = recentMessages.get(i);
            if ("USER".equals(msg.getRole())) {
                messageList.add(LlmMessage.user(msg.getContent()));
            } else if ("ASSISTANT".equals(msg.getRole())) {
                messageList.add(LlmMessage.assistant(msg.getContent()));
            }
        }
        messageList.add(LlmMessage.user(currentContent));
        return messageList;
    }

    /**
     * H7: 传递上下文的内部数据类
     */
    private record SendMessageContext(ChatSession session) {}

    @Override
    public List<ChatSession> getSessions(Long userId) {
        return sessionMapper.selectList(
                new LambdaQueryWrapper<ChatSession>()
                        .eq(ChatSession::getUserId, userId)
                        .eq(ChatSession::getIsDeleted, false)
                        .orderByDesc(ChatSession::getLastMessageAt)
        );
    }

    @Override
    public List<ChatMessage> getMessages(Long sessionId, int page, int size) {
        Page<ChatMessage> p = new Page<>(page + 1, size);
        Page<ChatMessage> result = messageMapper.selectPage(p,
                new LambdaQueryWrapper<ChatMessage>()
                        .eq(ChatMessage::getSessionId, sessionId)
                        .orderByAsc(ChatMessage::getCreatedAt)
        );
        return result.getRecords();
    }

    /**
     * T5-03 辅助：重新生成 AI 回复（不创建新用户消息，不消耗配额）
     */
    @Override
    public ChatMessage regenerateReply(Long userId, Long sessionId, Long characterId) {
        // 1. 查用户
        User user = userMapper.selectById(userId);
        if (user == null) {
            throw new BusinessException(ErrorCode.USER_NOT_FOUND, "用户不存在");
        }
        boolean isPaid = "MONTHLY".equals(user.getSubscriptionType())
                || "QUARTERLY".equals(user.getSubscriptionType());

        // 2. 查角色
        Character character = characterService.getById(characterId);
        if (character == null) {
            throw new BusinessException(ErrorCode.CHARACTER_NOT_FOUND, "角色不存在");
        }

        // 3. 查会话
        ChatSession session = sessionMapper.selectById(sessionId);
        if (session == null) {
            throw new BusinessException(ErrorCode.SESSION_NOT_FOUND, "会话不存在");
        }

        // 4. 查询最近 N 轮历史消息（上下文窗口），排除已软删除的消息
        int pageSize = contextWindowRounds * 2;
        Page<ChatMessage> historyPage = messageMapper.selectPage(
                new Page<>(1, pageSize),
                new LambdaQueryWrapper<ChatMessage>()
                        .eq(ChatMessage::getSessionId, sessionId)
                        .eq(ChatMessage::getIsDeleted, false)
                        .orderByDesc(ChatMessage::getCreatedAt)
        );
        List<ChatMessage> recentMessages = historyPage.getRecords();

        // 5. 将历史消息转为 LlmMessage 列表（按时间正序）
        List<LlmMessage> messageList = new ArrayList<>();
        for (int i = recentMessages.size() - 1; i >= 0; i--) {
            ChatMessage msg = recentMessages.get(i);
            if ("USER".equals(msg.getRole())) {
                messageList.add(LlmMessage.user(msg.getContent()));
            } else if ("ASSISTANT".equals(msg.getRole())) {
                messageList.add(LlmMessage.assistant(msg.getContent()));
            }
        }

        // 6. 渲染 System Prompt
        String renderedSystemPrompt = systemPromptService.renderPrompt(characterId, userId);

        // 7. 调用 LLM
        String aiContent = llmService.chat(renderedSystemPrompt, messageList, isPaid);
        log.info("Chat LLM regenerate response: userId={}, characterId={}, sessionId={}",
                userId, characterId, sessionId);

        // 8. 保存 AI 回复（多段拆分）— 不在事务内，因为不影响配额
        List<MessageParser.ParsedSegment> segments = MessageParser.parse(aiContent);
        ChatMessage aiMsg = null;
        for (MessageParser.ParsedSegment seg : segments) {
            ChatMessage msg = ChatMessage.builder()
                    .sessionId(sessionId)
                    .role("ASSISTANT")
                    .content(seg.getContent())
                    .isAction(seg.isAction())
                    .isRegenerated(true)
                    .build();
            messageMapper.insert(msg);
            if (aiMsg == null) {
                aiMsg = msg;
            } else if (!seg.isAction() && aiMsg.getIsAction()) {
                aiMsg = msg;
            }
        }
        if (aiMsg == null) {
            aiMsg = ChatMessage.builder()
                    .sessionId(sessionId)
                    .role("ASSISTANT")
                    .content(aiContent)
                    .isAction(false)
                    .isRegenerated(true)
                    .build();
            messageMapper.insert(aiMsg);
        }

        // 9. 更新会话（不消耗配额，不递增用户消息计数）
        session.setLastMessageAt(LocalDateTime.now());
        sessionMapper.updateById(session);

        return aiMsg;
    }
}
