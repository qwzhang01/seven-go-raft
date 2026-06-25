package com.yuexia.service.impl;

import com.yuexia.dto.*;
import com.yuexia.entity.ChatMessage;
import com.yuexia.entity.ChatSession;
import com.yuexia.entity.MessageReport;
import com.yuexia.entity.User;
import com.yuexia.exception.BusinessException;
import com.yuexia.exception.ErrorCode;
import com.yuexia.mapper.ChatMessageMapper;
import com.yuexia.mapper.ChatSessionMapper;
import com.yuexia.mapper.MessageReportMapper;
import com.yuexia.mapper.UserMapper;
import com.yuexia.service.ChatMessageService;
import com.yuexia.service.ChatService;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.ArrayList;
import java.util.List;

@Slf4j
@Service
@RequiredArgsConstructor
public class ChatMessageServiceImpl implements ChatMessageService {

    private final ChatSessionMapper sessionMapper;
    private final ChatMessageMapper messageMapper;
    private final ChatService chatService;
    private final UserMapper userMapper;
    private final MessageReportMapper messageReportMapper;

    private static final int FREE_DAILY_LIMIT = 30;

    // ===== T5-01: 发送消息 =====

    @Override
    @Transactional
    public SendMessageResponseVO sendMessage(Long userId, Long sessionId, SendMessageRequest request) {
        // 1. 校验会话归属
        ChatSession session = sessionMapper.selectById(sessionId);
        if (session == null || session.getIsDeleted()) {
            throw new BusinessException(ErrorCode.PARAM_VALIDATION_FAILED, "会话不存在");
        }
        if (!session.getUserId().equals(userId)) {
            throw new BusinessException(ErrorCode.ACCESS_DENIED, "无权操作此会话");
        }

        // 2. 委托给原有 ChatService.sendMessage 处理 LLM 交互
        ChatMessage aiMsg = chatService.sendMessage(userId, session.getCharacterId(), request.getContent());

        // 3. 重新查询会话（sendMessage 中已更新 unreadCount/messageCount）
        session = sessionMapper.selectById(sessionId);

        // 4. 构建响应 VO
        // 用户消息（最近一条 USER 消息）
        ChatMessage lastUserMsg = messageMapper.selectOne(
                new com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper<ChatMessage>()
                        .eq(ChatMessage::getSessionId, sessionId)
                        .eq(ChatMessage::getRole, "USER")
                        .eq(ChatMessage::getIsDeleted, false)
                        .orderByDesc(ChatMessage::getCreatedAt)
                        .last("LIMIT 1"));

        MessageVO userMessageVO = MessageVO.builder()
                .id(lastUserMsg.getId())
                .role(lastUserMsg.getRole())
                .content(lastUserMsg.getContent())
                .createdAt(lastUserMsg.getCreatedAt().toString())
                .build();

        // AI 消息
        MessageVO assistantMessageVO = MessageVO.builder()
                .id(aiMsg.getId())
                .role(aiMsg.getRole())
                .content(aiMsg.getContent())
                .isAction(aiMsg.getIsAction())
                .createdAt(aiMsg.getCreatedAt().toString())
                .build();

        // 查询是否有动作描述段（isAction=true 的 AI 消息）
        MessageVO assistantMessage2 = null;
        List<ChatMessage> recentAiMessages = messageMapper.selectList(
                new com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper<ChatMessage>()
                        .eq(ChatMessage::getSessionId, sessionId)
                        .eq(ChatMessage::getRole, "ASSISTANT")
                        .eq(ChatMessage::getIsDeleted, false)
                        .orderByDesc(ChatMessage::getCreatedAt)
                        .last("LIMIT 5"));
        for (ChatMessage m : recentAiMessages) {
            if (m.getIsAction() != null && m.getIsAction() && !m.getId().equals(aiMsg.getId())) {
                assistantMessage2 = MessageVO.builder()
                        .id(m.getId())
                        .role(m.getRole())
                        .content(m.getContent())
                        .isAction(true)
                        .createdAt(m.getCreatedAt().toString())
                        .build();
                break;
            }
        }

        // T5-01: 计算配额剩余
        Integer quotaRemaining = calculateQuotaRemaining(userId);

        return SendMessageResponseVO.builder()
                .userMessage(userMessageVO)
                .assistantMessage(assistantMessageVO)
                .assistantMessage2(assistantMessage2)
                .quotaRemaining(quotaRemaining)
                .build();
    }

    // ===== T5-02: 消息历史（游标分页）=====

    @Override
    public MessageHistoryVO getMessageHistory(Long userId, Long sessionId, Long before, int limit) {
        // 校验会话归属
        ChatSession session = sessionMapper.selectById(sessionId);
        if (session == null || session.getIsDeleted()) {
            throw new BusinessException(ErrorCode.PARAM_VALIDATION_FAILED, "会话不存在");
        }
        if (!session.getUserId().equals(userId)) {
            throw new BusinessException(ErrorCode.ACCESS_DENIED, "无权访问此会话");
        }

        // T4-05: 进入聊天页（获取消息历史时）清零未读计数
        if (session.getUnreadCount() != null && session.getUnreadCount() > 0) {
            session.setUnreadCount(0);
            sessionMapper.updateById(session);
        }

        // 查询消息
        com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper<ChatMessage> wrapper =
                new com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper<ChatMessage>()
                        .eq(ChatMessage::getSessionId, sessionId)
                        .eq(ChatMessage::getIsDeleted, false)
                        .orderByDesc(ChatMessage::getCreatedAt);

        if (before != null) {
            // 游标：只取 ID 小于 before 的消息（消息 ID 递增）
            wrapper.lt(ChatMessage::getId, before);
        }

        wrapper.last("LIMIT " + (limit + 1)); // 多取 1 条判断 hasMore

        List<ChatMessage> messages = messageMapper.selectList(wrapper);
        boolean hasMore = messages.size() > limit;
        if (hasMore) {
            messages = messages.subList(0, limit);
        }

        List<MessageVO> items = new ArrayList<>();
        for (ChatMessage m : messages) {
            items.add(MessageVO.builder()
                    .id(m.getId())
                    .role(m.getRole())
                    .content(m.getContent())
                    .isAction(m.getIsAction())
                    .isRegenerated(m.getIsRegenerated())
                    .status(m.getStatus())
                    .createdAt(m.getCreatedAt().toString())
                    .build());
        }

        return MessageHistoryVO.builder()
                .items(items)
                .hasMore(hasMore)
                .build();
    }

    // ===== T5-03: 重新生成回复 =====

    @Override
    @Transactional
    public SendMessageResponseVO regenerateMessage(Long userId, Long sessionId, Long messageId) {
        // 校验会话归属
        ChatSession session = sessionMapper.selectById(sessionId);
        if (session == null || session.getIsDeleted()) {
            throw new BusinessException(ErrorCode.PARAM_VALIDATION_FAILED, "会话不存在");
        }
        if (!session.getUserId().equals(userId)) {
            throw new BusinessException(ErrorCode.ACCESS_DENIED, "无权操作此会话");
        }

        // 找到被重新生成的消息（必须是 ASSISTANT 消息）
        ChatMessage originalMsg = messageMapper.selectById(messageId);
        if (originalMsg == null || !"ASSISTANT".equals(originalMsg.getRole())) {
            throw new BusinessException(ErrorCode.PARAM_VALIDATION_FAILED, "只能重新生成 AI 回复");
        }

        // 找到该消息之前的用户消息
        ChatMessage userMsg = messageMapper.selectOne(
                new com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper<ChatMessage>()
                        .eq(ChatMessage::getSessionId, sessionId)
                        .eq(ChatMessage::getRole, "USER")
                        .eq(ChatMessage::getIsDeleted, false)
                        .lt(ChatMessage::getId, messageId)
                        .orderByDesc(ChatMessage::getCreatedAt)
                        .last("LIMIT 1"));

        if (userMsg == null) {
            throw new BusinessException(ErrorCode.PARAM_VALIDATION_FAILED, "找不到对应的用户消息");
        }

        // 软删除原消息（设置 isDeleted=true）
        originalMsg.setIsDeleted(true);
        originalMsg.setIsRegenerated(true);
        messageMapper.updateById(originalMsg);

        // 重新调用 LLM（不创建新用户消息，不消耗配额）
        ChatMessage newAiMsg = chatService.regenerateReply(userId, sessionId, session.getCharacterId());

        // 标记新消息为重新生成的，并关联原消息 ID
        newAiMsg.setIsRegenerated(true);
        newAiMsg.setOriginalMessageId(messageId);
        messageMapper.updateById(newAiMsg);

        MessageVO assistantMessageVO = MessageVO.builder()
                .id(newAiMsg.getId())
                .role(newAiMsg.getRole())
                .content(newAiMsg.getContent())
                .isAction(newAiMsg.getIsAction())
                .isRegenerated(true)
                .createdAt(newAiMsg.getCreatedAt().toString())
                .build();

        // 找到对应的用户消息 VO
        MessageVO userMessageVO = MessageVO.builder()
                .id(userMsg.getId())
                .role(userMsg.getRole())
                .content(userMsg.getContent())
                .createdAt(userMsg.getCreatedAt().toString())
                .build();

        // 重新生成不消耗配额，返回当前剩余配额
        Integer quotaRemaining = calculateQuotaRemaining(userId);

        return SendMessageResponseVO.builder()
                .userMessage(userMessageVO)
                .assistantMessage(assistantMessageVO)
                .quotaRemaining(quotaRemaining)
                .build();
    }

    // ===== T5-04: 举报消息 =====

    @Override
    @Transactional
    public ReportMessageVO reportMessage(Long userId, Long sessionId, Long messageId, ReportMessageRequest request) {
        // 校验会话归属
        ChatSession session = sessionMapper.selectById(sessionId);
        if (session == null || session.getIsDeleted()) {
            throw new BusinessException(ErrorCode.PARAM_VALIDATION_FAILED, "会话不存在");
        }
        if (!session.getUserId().equals(userId)) {
            throw new BusinessException(ErrorCode.ACCESS_DENIED, "无权操作此会话");
        }

        // 校验消息存在
        ChatMessage msg = messageMapper.selectById(messageId);
        if (msg == null || !msg.getSessionId().equals(sessionId)) {
            throw new BusinessException(ErrorCode.PARAM_VALIDATION_FAILED, "消息不存在");
        }

        // 将举报记录存入数据库
        MessageReport report = MessageReport.builder()
                .userId(userId)
                .messageId(messageId)
                .sessionId(sessionId)
                .reason(request.getReason())
                .detail(request.getDetail())
                .status("pending")
                .build();
        messageReportMapper.insert(report);

        // 同时在消息上标记举报原因（便于审核时快速定位）
        msg.setReportReason(request.getReason());
        messageMapper.updateById(msg);

        log.info("Message reported: userId={}, sessionId={}, messageId={}, reason={}, reportId={}",
                userId, sessionId, messageId, request.getReason(), report.getId());

        return ReportMessageVO.builder()
                .reportId(report.getId())
                .build();
    }

    // ===== 辅助方法 =====

    /**
     * 计算用户剩余消息配额
     * 付费用户返回 -1（无限）
     * 免费用户返回 FREE_DAILY_LIMIT - todayMessageCount
     */
    private Integer calculateQuotaRemaining(Long userId) {
        User user = userMapper.selectById(userId);
        if (user == null) {
            return null;
        }
        if ("MONTHLY".equals(user.getSubscriptionType())
                || "QUARTERLY".equals(user.getSubscriptionType())) {
            return -1; // 无限
        }
        int used = user.getTodayMessageCount() != null ? user.getTodayMessageCount() : 0;
        return Math.max(0, FREE_DAILY_LIMIT - used);
    }
}
