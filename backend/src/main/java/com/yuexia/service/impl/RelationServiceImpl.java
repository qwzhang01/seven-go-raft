package com.yuexia.service.impl;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.core.conditions.update.LambdaUpdateWrapper;
import com.yuexia.dto.*;
import com.yuexia.entity.Character;
import com.yuexia.entity.ChatMessage;
import com.yuexia.entity.ChatSession;
import com.yuexia.entity.Memory;
import com.yuexia.entity.User;
import com.yuexia.entity.UserCharacterRelation;
import com.yuexia.exception.BusinessException;
import com.yuexia.exception.ErrorCode;
import com.yuexia.mapper.CharacterMapper;
import com.yuexia.mapper.ChatMessageMapper;
import com.yuexia.mapper.ChatSessionMapper;
import com.yuexia.mapper.MemoryMapper;
import com.yuexia.mapper.UserCharacterRelationMapper;
import com.yuexia.mapper.UserMapper;
import com.yuexia.service.RelationService;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.ArrayList;
import java.util.List;
import java.util.stream.Collectors;

@Slf4j
@Service
@RequiredArgsConstructor
public class RelationServiceImpl implements RelationService {

    private final UserCharacterRelationMapper relationMapper;
    private final CharacterMapper characterMapper;
    private final ChatSessionMapper sessionMapper;
    private final ChatMessageMapper messageMapper;
    private final UserMapper userMapper;
    private final MemoryMapper memoryMapper;

    private static final int FREE_MAX_RELATIONS = 1;

    // ===== T6-01: 建立关系（加前置验证）=====

    @Override
    @Transactional
    public RelationDetailVO establishRelation(Long userId, EstablishRelationRequest request) {
        Long characterId = request.getCharacterId();
        String customNickname = request.getCustomNickname();
        // 1. 检查角色是否存在
        Character character = characterMapper.selectById(characterId);
        if (character == null) {
            throw new BusinessException(ErrorCode.PARAM_VALIDATION_FAILED, "角色不存在");
        }

        // 2. 检查是否已有关系
        UserCharacterRelation existingRelation = relationMapper.selectOne(
                new LambdaQueryWrapper<UserCharacterRelation>()
                        .eq(UserCharacterRelation::getUserId, userId)
                        .eq(UserCharacterRelation::getCharacterId, characterId)
                        .ne(UserCharacterRelation::getStatus, "CANCELLED"));

        if (existingRelation != null) {
            throw new BusinessException(ErrorCode.RELATION_ALREADY_EXISTS, "已建立关系");
        }

        // 3. 检查聊天轮数（>= 5 轮 = 10 条消息）
        // H9: 查该用户与该角色的所有未删除会话的消息总数（不只是单会话）
        List<ChatSession> allSessions = sessionMapper.selectList(
                new LambdaQueryWrapper<ChatSession>()
                        .eq(ChatSession::getUserId, userId)
                        .eq(ChatSession::getCharacterId, characterId)
                        .eq(ChatSession::getIsDeleted, false));

        if (!allSessions.isEmpty()) {
            List<Long> sessionIds = allSessions.stream().map(ChatSession::getId).collect(Collectors.toList());
            Long totalMessageCount = messageMapper.selectCount(
                    new LambdaQueryWrapper<ChatMessage>()
                            .in(ChatMessage::getSessionId, sessionIds)
                            .eq(ChatMessage::getIsDeleted, false));
            if (totalMessageCount < 10) { // 5轮 = 10条消息
                throw new BusinessException(ErrorCode.CHAT_ROUNDS_INSUFFICIENT, "需要至少5轮对话才能建立关系");
            }
        } else {
            throw new BusinessException(ErrorCode.CHAT_ROUNDS_INSUFFICIENT, "需要至少5轮对话才能建立关系");
        }

        // 4. 检查免费用户关系上限
        Long existingCount = relationMapper.selectCount(
                new LambdaQueryWrapper<UserCharacterRelation>()
                        .eq(UserCharacterRelation::getUserId, userId)
                        .ne(UserCharacterRelation::getStatus, "CANCELLED"));

        // 从用户订阅信息获取 maxFreeRelations
        int maxFreeRelations = getMaxFreeRelations(userId);
        if (existingCount >= maxFreeRelations) {
            throw new BusinessException(ErrorCode.FREE_RELATION_LIMIT, "免费用户关系上限");
        }

        // 5. 创建关系
        UserCharacterRelation relation = UserCharacterRelation.builder()
                .userId(userId)
                .characterId(characterId)
                .status("ESTABLISHED")
                .nickname(customNickname)
                .intimacyLevel(10)
                .establishedAt(java.time.LocalDateTime.now())
                .build();
        relationMapper.insert(relation);

        log.info("Relation established: userId={}, characterId={}", userId, characterId);

        // 6. 构建返回 VO
        return buildRelationDetailVO(relation, character);
    }

    // ===== T6-02: 我的关系列表 =====

    @Override
    public RelationListVO getRelationList(Long userId) {
        List<UserCharacterRelation> relations = relationMapper.selectList(
                new LambdaQueryWrapper<UserCharacterRelation>()
                        .eq(UserCharacterRelation::getUserId, userId)
                        .ne(UserCharacterRelation::getStatus, "CANCELLED")
                        .orderByDesc(UserCharacterRelation::getEstablishedAt));

        Long totalCount = relationMapper.selectCount(
                new LambdaQueryWrapper<UserCharacterRelation>()
                        .eq(UserCharacterRelation::getUserId, userId)
                        .ne(UserCharacterRelation::getStatus, "CANCELLED"));

        int maxFreeRelations = getMaxFreeRelations(userId);
        boolean canEstablishMore = totalCount < maxFreeRelations;

        // M7: 批量查询角色，避免 N+1 查询
        List<Long> characterIds = relations.stream()
                .map(UserCharacterRelation::getCharacterId)
                .distinct()
                .collect(Collectors.toList());

        java.util.Map<Long, Character> characterMap = new java.util.HashMap<>();
        if (!characterIds.isEmpty()) {
            List<Character> characters = characterMapper.selectBatchIds(characterIds);
            for (Character c : characters) {
                characterMap.put(c.getId(), c);
            }
        }

        List<RelationItemVO> items = new ArrayList<>();
        for (UserCharacterRelation r : relations) {
            Character c = characterMap.get(r.getCharacterId());
            if (c == null) continue;

            // 获取最后一条消息
            String lastMessage = null;
            String lastMessageAt = null;
            ChatSession lastSession = sessionMapper.selectOne(
                    new LambdaQueryWrapper<ChatSession>()
                            .eq(ChatSession::getUserId, userId)
                            .eq(ChatSession::getCharacterId, c.getId())
                            .eq(ChatSession::getIsDeleted, false)
                            .orderByDesc(ChatSession::getLastMessageAt)
                            .last("LIMIT 1"));

            if (lastSession != null) {
                ChatMessage lastMsg = messageMapper.selectOne(
                        new LambdaQueryWrapper<ChatMessage>()
                                .eq(ChatMessage::getSessionId, lastSession.getId())
                                .eq(ChatMessage::getIsDeleted, false)
                                .orderByDesc(ChatMessage::getCreatedAt)
                                .last("LIMIT 1"));
                if (lastMsg != null) {
                    lastMessage = lastMsg.getContent();
                    lastMessageAt = lastMsg.getCreatedAt().toString();
                }
            }

            items.add(RelationItemVO.builder()
                    .characterId(c.getId())
                    .characterName(c.getName())
                    .characterType(c.getType())
                    .characterAvatarColor(c.getAvatarColor())
                    .characterOccupation(c.getOccupation())
                    .characterOneLiner(c.getOneLiner())
                    .characterLocation(c.getLocation())
                    .status(r.getStatus())
                    .customNickname(r.getNickname())
                    .intimacyLevel(r.getIntimacyLevel())
                    .lastMessage(lastMessage)
                    .lastMessageAt(lastMessageAt)
                    .build());
        }

        return RelationListVO.builder()
                .relations(items)
                .maxFreeRelations(maxFreeRelations)
                .canEstablishMore(canEstablishMore)
                .build();
    }

    // ===== T6-03: 关系详情 =====

    @Override
    public RelationDetailVO getRelationDetail(Long userId, Long characterId) {
        UserCharacterRelation relation = relationMapper.selectOne(
                new LambdaQueryWrapper<UserCharacterRelation>()
                        .eq(UserCharacterRelation::getUserId, userId)
                        .eq(UserCharacterRelation::getCharacterId, characterId)
                        .ne(UserCharacterRelation::getStatus, "CANCELLED"));

        if (relation == null) {
            throw new BusinessException(ErrorCode.PARAM_VALIDATION_FAILED, "关系不存在");
        }

        Character character = characterMapper.selectById(characterId);
        return buildRelationDetailVO(relation, character);
    }

    // ===== T6-04: 删除关系 =====

    @Override
    @Transactional
    public void deleteRelation(Long userId, Long characterId) {
        UserCharacterRelation relation = relationMapper.selectOne(
                new LambdaQueryWrapper<UserCharacterRelation>()
                        .eq(UserCharacterRelation::getUserId, userId)
                        .eq(UserCharacterRelation::getCharacterId, characterId)
                        .ne(UserCharacterRelation::getStatus, "CANCELLED"));

        if (relation == null) {
            throw new BusinessException(ErrorCode.PARAM_VALIDATION_FAILED, "关系不存在");
        }

        // 软删除
        relation.setStatus("CANCELLED");
        relationMapper.updateById(relation);

        // 标记关联记忆为"无关系关联"（软删除），保留 30 天
        // 通过 is_deleted=true 实现软删除，AI 对话不再注入这些记忆
        List<Memory> memories = memoryMapper.selectList(
                new LambdaQueryWrapper<Memory>()
                        .eq(Memory::getUserId, userId)
                        .eq(Memory::getCharacterId, characterId)
                        .eq(Memory::getIsDeleted, false));
        if (!memories.isEmpty()) {
            List<Long> memoryIds = memories.stream().map(Memory::getId).collect(Collectors.toList());
            memoryMapper.update(null,
                    new LambdaUpdateWrapper<Memory>()
                            .in(Memory::getId, memoryIds)
                            .set(Memory::getIsDeleted, true));
        }

        // 解除后角色回到 chatting 状态（更新会话的 relationStatus）
        List<ChatSession> sessions = sessionMapper.selectList(
                new LambdaQueryWrapper<ChatSession>()
                        .eq(ChatSession::getUserId, userId)
                        .eq(ChatSession::getCharacterId, characterId)
                        .eq(ChatSession::getIsDeleted, false));
        if (!sessions.isEmpty()) {
            List<Long> sessionIds = sessions.stream().map(ChatSession::getId).collect(Collectors.toList());
            sessionMapper.update(null,
                    new LambdaUpdateWrapper<ChatSession>()
                            .in(ChatSession::getId, sessionIds)
                            .set(ChatSession::getRelationStatus, "chatting"));
        }

        log.info("Relation deleted: userId={}, characterId={}, memoriesMarked={}, sessionsUpdated={}",
                userId, characterId, memories.size(), sessions.size());
    }

    // ===== 辅助方法 =====

    private RelationDetailVO buildRelationDetailVO(UserCharacterRelation relation, Character character) {
        // 会话统计
        Long sessionCount = sessionMapper.selectCount(
                new LambdaQueryWrapper<ChatSession>()
                        .eq(ChatSession::getUserId, relation.getUserId())
                        .eq(ChatSession::getCharacterId, relation.getCharacterId())
                        .eq(ChatSession::getIsDeleted, false));

        Long totalMessages = messageMapper.selectCount(
                new LambdaQueryWrapper<ChatMessage>()
                        .eq(ChatMessage::getIsDeleted, false)
                        .in(ChatMessage::getSessionId,
                                sessionMapper.selectList(
                                        new LambdaQueryWrapper<ChatSession>()
                                                .eq(ChatSession::getUserId, relation.getUserId())
                                                .eq(ChatSession::getCharacterId, relation.getCharacterId())
                                                .eq(ChatSession::getIsDeleted, false))
                                        .stream().map(ChatSession::getId).toList()));

        // 记忆列表
        List<CharacterDetailVO.MemoryItemVO> memories = memoryMapper.selectList(
                new LambdaQueryWrapper<Memory>()
                        .eq(Memory::getUserId, relation.getUserId())
                        .eq(Memory::getCharacterId, relation.getCharacterId())
                        .eq(Memory::getIsDeleted, false)
                        .ne(Memory::getMemoryType, "SUMMARY")
                        .orderByDesc(Memory::getImportance))
                .stream()
                .map(m -> CharacterDetailVO.MemoryItemVO.builder()
                        .id(m.getId())
                        .content(m.getContent())
                        .category(m.getCategory())
                        .importance(m.getImportance())
                        .createdAt(m.getCreatedAt() != null ? m.getCreatedAt().toString() : null)
                        .build())
                .collect(Collectors.toList());

        return RelationDetailVO.builder()
                .characterId(character.getId())
                .characterName(character.getName())
                .characterType(character.getType())
                .characterAvatarColor(character.getAvatarColor())
                .characterOccupation(character.getOccupation())
                .characterOneLiner(character.getOneLiner())
                .characterLocation(character.getLocation())
                .status(relation.getStatus())
                .customNickname(relation.getNickname())
                .intimacyLevel(relation.getIntimacyLevel())
                .establishedAt(relation.getEstablishedAt() != null ? relation.getEstablishedAt().toString() : null)
                .sessionCount(sessionCount.intValue())
                .totalMessages(totalMessages.intValue())
                .memories(memories)
                .build();
    }

    /**
     * 根据用户订阅类型获取最大免费关系数
     * 付费用户返回 Integer.MAX_VALUE（无限）
     * 免费用户返回 FREE_MAX_RELATIONS（1）
     */
    private int getMaxFreeRelations(Long userId) {
        User user = userMapper.selectById(userId);
        if (user == null) {
            return FREE_MAX_RELATIONS;
        }
        if ("MONTHLY".equals(user.getSubscriptionType())
                || "QUARTERLY".equals(user.getSubscriptionType())) {
            return Integer.MAX_VALUE; // 付费用户无限
        }
        return FREE_MAX_RELATIONS;
    }
}
