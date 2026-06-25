package com.yuexia.service.impl;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.yuexia.dto.*;
import com.yuexia.entity.Memory;
import com.yuexia.entity.UserCharacterRelation;
import com.yuexia.exception.BusinessException;
import com.yuexia.exception.ErrorCode;
import com.yuexia.mapper.MemoryMapper;
import com.yuexia.mapper.UserCharacterRelationMapper;
import com.yuexia.service.MemoryService;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;

import java.util.List;
import java.util.stream.Collectors;

@Slf4j
@Service
@RequiredArgsConstructor
public class MemoryServiceImpl implements MemoryService {

    private final MemoryMapper memoryMapper;
    private final UserCharacterRelationMapper relationMapper;

    @Override
    public String buildMemoryContext(Long userId, Long characterId) {
        List<Memory> memories = memoryMapper.selectList(
                new LambdaQueryWrapper<Memory>()
                        .eq(Memory::getUserId, userId)
                        .eq(Memory::getCharacterId, characterId)
                        .eq(Memory::getIsDeleted, false)
                        .orderByDesc(Memory::getImportance)
                        .last("LIMIT 5")
        );

        if (memories.isEmpty()) {
            return "（这是你们第一次聊天，你还没有关于对方的记忆）";
        }

        return memories.stream()
                .map(m -> "- " + m.getContent())
                .collect(Collectors.joining("\n", "关于对方的记忆：\n", ""));
    }

    // ===== T7-01: 获取角色对用户的记忆列表 =====

    @Override
    public MemoryListVO getMemoryList(Long userId, Long characterId) {
        // 验证关系
        verifyRelation(userId, characterId);

        // 查询第3层记忆（FACT + EVENT），按 importance 降序
        List<Memory> memories = memoryMapper.selectList(
                new LambdaQueryWrapper<Memory>()
                        .eq(Memory::getUserId, userId)
                        .eq(Memory::getCharacterId, characterId)
                        .eq(Memory::getIsDeleted, false)
                        .ne(Memory::getMemoryType, "SUMMARY") // 排除第2层摘要
                        .orderByDesc(Memory::getImportance));

        List<MemoryItemVO> items = memories.stream()
                .map(m -> MemoryItemVO.builder()
                        .id(m.getId())
                        .content(m.getContent())
                        .category(m.getCategory())
                        .importance(m.getImportance())
                        .isUserEdited(m.getIsUserEdited())
                        .createdAt(m.getCreatedAt() != null ? m.getCreatedAt().toString() : null)
                        .updatedAt(m.getUpdatedAt() != null ? m.getUpdatedAt().toString() : null)
                        .build())
                .collect(Collectors.toList());

        return MemoryListVO.builder()
                .characterId(characterId)
                .memories(items)
                .build();
    }

    // ===== T7-02: 更新记忆条目 =====

    @Override
    public MemoryItemVO updateMemory(Long userId, Long characterId, Long memoryId, UpdateMemoryRequest request) {
        // 验证关系
        verifyRelation(userId, characterId);

        // 查询记忆
        Memory memory = memoryMapper.selectById(memoryId);
        if (memory == null || memory.getIsDeleted()) {
            throw new BusinessException(ErrorCode.PARAM_VALIDATION_FAILED, "记忆不存在");
        }
        if (!memory.getUserId().equals(userId) || !memory.getCharacterId().equals(characterId)) {
            throw new BusinessException(ErrorCode.ACCESS_DENIED, "无权修改该记忆");
        }

        // 更新
        if (request.getContent() != null) {
            memory.setContent(request.getContent());
        }
        if (request.getCategory() != null) {
            memory.setCategory(request.getCategory());
        }
        memory.setIsUserEdited(true);
        memoryMapper.updateById(memory);

        log.info("Memory updated: userId={}, characterId={}, memoryId={}", userId, characterId, memoryId);

        return MemoryItemVO.builder()
                .id(memory.getId())
                .content(memory.getContent())
                .category(memory.getCategory())
                .importance(memory.getImportance())
                .isUserEdited(memory.getIsUserEdited())
                .createdAt(memory.getCreatedAt() != null ? memory.getCreatedAt().toString() : null)
                .updatedAt(memory.getUpdatedAt() != null ? memory.getUpdatedAt().toString() : null)
                .build();
    }

    // ===== T7-03: 删除记忆条目 =====

    @Override
    public void deleteMemory(Long userId, Long characterId, Long memoryId) {
        // 验证关系
        verifyRelation(userId, characterId);

        // 查询记忆
        Memory memory = memoryMapper.selectById(memoryId);
        if (memory == null || memory.getIsDeleted()) {
            throw new BusinessException(ErrorCode.PARAM_VALIDATION_FAILED, "记忆不存在");
        }
        if (!memory.getUserId().equals(userId) || !memory.getCharacterId().equals(characterId)) {
            throw new BusinessException(ErrorCode.ACCESS_DENIED, "无权删除该记忆");
        }

        // 软删除
        memory.setIsDeleted(true);
        memoryMapper.updateById(memory);

        log.info("Memory deleted: userId={}, characterId={}, memoryId={}", userId, characterId, memoryId);
    }

    // ===== 辅助方法 =====

    private void verifyRelation(Long userId, Long characterId) {
        Long relationCount = relationMapper.selectCount(
                new LambdaQueryWrapper<UserCharacterRelation>()
                        .eq(UserCharacterRelation::getUserId, userId)
                        .eq(UserCharacterRelation::getCharacterId, characterId)
                        .eq(UserCharacterRelation::getStatus, "ESTABLISHED"));

        if (relationCount == 0) {
            throw new BusinessException(ErrorCode.MEMORY_ACCESS_DENIED, "未建立关系无权访问记忆");
        }
    }
}
