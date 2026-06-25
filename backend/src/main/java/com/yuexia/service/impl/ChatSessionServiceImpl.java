package com.yuexia.service.impl;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.yuexia.dto.*;
import com.yuexia.entity.*;
import com.yuexia.entity.Character;
import com.yuexia.exception.BusinessException;
import com.yuexia.exception.ErrorCode;
import com.yuexia.mapper.ChatMessageMapper;
import com.yuexia.mapper.ChatSessionMapper;
import com.yuexia.mapper.MemoryMapper;
import com.yuexia.mapper.SceneMapper;
import com.yuexia.mapper.UserCharacterRelationMapper;
import com.yuexia.mapper.CharacterMapper;
import com.yuexia.service.ChatSessionService;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;
import java.util.stream.Collectors;

@Slf4j
@Service
@RequiredArgsConstructor
public class ChatSessionServiceImpl implements ChatSessionService {

    private final ChatSessionMapper sessionMapper;
    private final CharacterMapper characterMapper;
    private final UserCharacterRelationMapper relationMapper;
    private final ChatMessageMapper messageMapper;
    private final MemoryMapper memoryMapper;
    private final SceneMapper sceneMapper;

    // ===== T4-01: 创建/获取会话 =====

    @Override
    @Transactional
    public SessionVO createOrGetSession(Long userId, Long characterId) {
        // 检查角色是否存在
        Character character = characterMapper.selectById(characterId);
        if (character == null) {
            throw new BusinessException(ErrorCode.PARAM_VALIDATION_FAILED, "角色不存在");
        }

        // L4: 查找已有会话（未删除）— 使用唯一条件查询，配合事务保证不会重复创建
        ChatSession session = sessionMapper.selectOne(
                new LambdaQueryWrapper<ChatSession>()
                        .eq(ChatSession::getUserId, userId)
                        .eq(ChatSession::getCharacterId, characterId)
                        .eq(ChatSession::getIsDeleted, false));

        if (session == null) {
            // 创建新会话
            session = ChatSession.builder()
                    .userId(userId)
                    .characterId(characterId)
                    .lastMessageAt(LocalDateTime.now())
                    .isDeleted(false)
                    .unreadCount(0)
                    .build();
            sessionMapper.insert(session);
            log.info("Created new session: id={}, userId={}, characterId={}", session.getId(), userId, characterId);
        }

        // 构建返回 VO
        boolean hasRelation = relationMapper.selectCount(
                new LambdaQueryWrapper<UserCharacterRelation>()
                        .eq(UserCharacterRelation::getUserId, userId)
                        .eq(UserCharacterRelation::getCharacterId, characterId)
                        .ne(UserCharacterRelation::getStatus, "CANCELLED")) > 0;

        return SessionVO.builder()
                .id(session.getId())
                .characterId(character.getId())
                .characterName(character.getName())
                .characterType(character.getType())
                .characterAvatarColor(character.getAvatarColor())
                .characterOccupation(character.getOccupation())
                .hasRelation(hasRelation)
                .unreadCount(session.getUnreadCount())
                .lastMessage(null)
                .lastMessageAt(session.getLastMessageAt().toString())
                .build();
    }

    // ===== T4-02: 会话列表 =====

    @Override
    public SessionListVO getSessionList(Long userId, int page, int pageSize) {
        // H8: 使用 MyBatis-Plus 数据库分页替代内存分页
        Page<ChatSession> sessionPage = sessionMapper.selectPage(
                new Page<>(page, pageSize),
                new LambdaQueryWrapper<ChatSession>()
                        .eq(ChatSession::getUserId, userId)
                        .eq(ChatSession::getIsDeleted, false)
                        .orderByDesc(ChatSession::getLastMessageAt));

        List<ChatSession> pagedSessions = sessionPage.getRecords();
        long total = sessionPage.getTotal();
        boolean hasMore = sessionPage.getPages() > page;

        List<SessionListItemVO> items = new ArrayList<>();
        for (ChatSession s : pagedSessions) {
            Character c = characterMapper.selectById(s.getCharacterId());
            if (c == null) continue;

            boolean hasRelation = relationMapper.selectCount(
                    new LambdaQueryWrapper<UserCharacterRelation>()
                            .eq(UserCharacterRelation::getUserId, userId)
                            .eq(UserCharacterRelation::getCharacterId, c.getId())
                            .ne(UserCharacterRelation::getStatus, "CANCELLED")) > 0;

            // 获取最后一条消息
            String lastMessage = null;
            String lastMessageAt = s.getLastMessageAt() != null ? s.getLastMessageAt().toString() : null;

            items.add(SessionListItemVO.builder()
                    .id(s.getId())
                    .characterId(c.getId())
                    .characterName(c.getName())
                    .characterType(c.getType())
                    .characterAvatarColor(c.getAvatarColor())
                    .characterOccupation(c.getOccupation())
                    .hasRelation(hasRelation)
                    .unreadCount(s.getUnreadCount())
                    .lastMessage(lastMessage)
                    .lastMessageAt(lastMessageAt)
                    .build());
        }

        return SessionListVO.builder()
                .items(items)
                .total(total)
                .page(page)
                .pageSize(pageSize)
                .hasMore(hasMore)
                .build();
    }

    // ===== T4-03: 会话详情 =====

    @Override
    public SessionDetailVO getSessionDetail(Long userId, Long sessionId) {
        ChatSession session = sessionMapper.selectById(sessionId);
        if (session == null || session.getIsDeleted()) {
            throw new BusinessException(ErrorCode.PARAM_VALIDATION_FAILED, "会话不存在");
        }
        if (!session.getUserId().equals(userId)) {
            throw new BusinessException(ErrorCode.ACCESS_DENIED, "无权访问此会话");
        }

        Character c = characterMapper.selectById(session.getCharacterId());
        if (c == null) {
            throw new BusinessException(ErrorCode.PARAM_VALIDATION_FAILED, "角色不存在");
        }

        // 关系信息
        UserCharacterRelation relation = relationMapper.selectOne(
                new LambdaQueryWrapper<UserCharacterRelation>()
                        .eq(UserCharacterRelation::getUserId, userId)
                        .eq(UserCharacterRelation::getCharacterId, c.getId())
                        .ne(UserCharacterRelation::getStatus, "CANCELLED"));

        boolean hasRelation = relation != null;
        String relationStatus = hasRelation ? relation.getStatus() : null;
        String customNickname = hasRelation ? relation.getNickname() : null;

        // 消息统计（M7: 使用单次 COUNT 查询代替 N+1）
        Long messageCount = messageMapper.selectCount(
                new LambdaQueryWrapper<ChatMessage>()
                        .eq(ChatMessage::getSessionId, sessionId)
                        .eq(ChatMessage::getIsDeleted, false));

        // 场景信息（M7: 仅在 sceneId 非 null 时查询，减少无效查询）
        String sceneName = null;
        String atmosphere = null;
        if (c.getSceneId() != null) {
            Scene scene = sceneMapper.selectById(c.getSceneId());
            if (scene != null) {
                sceneName = scene.getName();
                atmosphere = scene.getAtmosphere();
            }
        }

        // 记忆和摘要（仅已建立关系时返回）
        List<CharacterDetailVO.MemoryItemVO> memories = new ArrayList<>();
        String summary = null;
        if (hasRelation) {
            // 查询第 3 层记忆（FACT + EVENT），按 importance 降序
            List<Memory> memoryList = memoryMapper.selectList(
                    new LambdaQueryWrapper<Memory>()
                            .eq(Memory::getUserId, userId)
                            .eq(Memory::getCharacterId, c.getId())
                            .eq(Memory::getIsDeleted, false)
                            .ne(Memory::getMemoryType, "SUMMARY")
                            .orderByDesc(Memory::getImportance));
            memories = memoryList.stream()
                    .map(m -> CharacterDetailVO.MemoryItemVO.builder()
                            .id(m.getId())
                            .content(m.getContent())
                            .category(m.getCategory())
                            .importance(m.getImportance())
                            .createdAt(m.getCreatedAt() != null ? m.getCreatedAt().toString() : null)
                            .build())
                    .collect(Collectors.toList());

            // 查询第 2 层记忆（SUMMARY）作为会话摘要
            Memory summaryMemory = memoryMapper.selectOne(
                    new LambdaQueryWrapper<Memory>()
                            .eq(Memory::getUserId, userId)
                            .eq(Memory::getCharacterId, c.getId())
                            .eq(Memory::getMemoryType, "SUMMARY")
                            .eq(Memory::getIsDeleted, false)
                            .orderByDesc(Memory::getCreatedAt)
                            .last("LIMIT 1"));
            if (summaryMemory != null) {
                summary = summaryMemory.getContent();
            }
        }

        // H9: 判断是否满足建立关系条件 — 查所有会话消息总数（不只是当前会话）
        boolean canEstablishRelation = !hasRelation
                && "available".equals(c.getRelationAvailability());
        if (canEstablishRelation) {
            // 查该用户与该角色的所有未删除会话的消息总数
            List<ChatSession> allSessions = sessionMapper.selectList(
                    new LambdaQueryWrapper<ChatSession>()
                            .eq(ChatSession::getUserId, userId)
                            .eq(ChatSession::getCharacterId, c.getId())
                            .eq(ChatSession::getIsDeleted, false));
            if (!allSessions.isEmpty()) {
                List<Long> sessionIds = allSessions.stream().map(ChatSession::getId).collect(Collectors.toList());
                Long totalMessages = messageMapper.selectCount(
                        new LambdaQueryWrapper<ChatMessage>()
                                .in(ChatMessage::getSessionId, sessionIds)
                                .eq(ChatMessage::getIsDeleted, false));
                canEstablishRelation = totalMessages >= 10;
            } else {
                canEstablishRelation = false;
            }
        }

        return SessionDetailVO.builder()
                .id(session.getId())
                .characterId(c.getId())
                .characterName(c.getName())
                .characterType(c.getType())
                .characterAvatarColor(c.getAvatarColor())
                .characterOccupation(c.getOccupation())
                .characterOneLiner(c.getOneLiner())
                .characterLocation(c.getLocation())
                .sceneId(c.getSceneId())
                .sceneName(sceneName)
                .atmosphere(atmosphere)
                .relationStatus(relationStatus)
                .customNickname(customNickname)
                .canEstablishRelation(canEstablishRelation)
                .messageCount(messageCount.intValue())
                .memories(memories)
                .summary(summary)
                .build();
    }

    // ===== T4-04: 删除会话 =====

    @Override
    @Transactional
    public void deleteSession(Long userId, Long sessionId) {
        ChatSession session = sessionMapper.selectById(sessionId);
        if (session == null || session.getIsDeleted()) {
            throw new BusinessException(ErrorCode.PARAM_VALIDATION_FAILED, "会话不存在");
        }
        if (!session.getUserId().equals(userId)) {
            throw new BusinessException(ErrorCode.ACCESS_DENIED, "无权删除此会话");
        }

        session.setIsDeleted(true);
        sessionMapper.updateById(session);
        log.info("Deleted session: id={}, userId={}", sessionId, userId);
    }
}
