package com.yuexia.service.impl;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.yuexia.dto.CharacterCardDTO;
import com.yuexia.dto.CharacterDetailVO;
import com.yuexia.entity.Character;
import com.yuexia.entity.CharacterStatusText;
import com.yuexia.entity.Memory;
import com.yuexia.entity.UserCharacterRelation;
import com.yuexia.exception.BusinessException;
import com.yuexia.exception.ErrorCode;
import com.yuexia.mapper.CharacterMapper;
import com.yuexia.mapper.CharacterStatusTextMapper;
import com.yuexia.mapper.MemoryMapper;
import com.yuexia.mapper.UserCharacterRelationMapper;
import com.yuexia.service.CharacterService;
import com.yuexia.util.JsonUtil;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;

import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.stream.Collectors;

@Slf4j
@Service
@RequiredArgsConstructor
public class CharacterServiceImpl implements CharacterService {

    private final CharacterMapper characterMapper;
    private final CharacterStatusTextMapper statusTextMapper;
    private final UserCharacterRelationMapper relationMapper;
    private final MemoryMapper memoryMapper;

    @Override
    public List<Character> listAll() {
        return characterMapper.selectList(
                new LambdaQueryWrapper<Character>()
                        .eq(Character::getEnabled, true)
                        .orderByAsc(Character::getSortOrder)
        );
    }

    @Override
    public Character getById(Long id) {
        return characterMapper.selectById(id);
    }

    // ===== T3-02: 角色详情（档案）=====

    @Override
    public CharacterDetailVO getCharacterDetail(Long userId, Long characterId) {
        Character c = characterMapper.selectById(characterId);
        if (c == null) {
            throw new BusinessException(ErrorCode.PARAM_VALIDATION_FAILED, "角色不存在");
        }

        // 检查关系
        UserCharacterRelation relation = relationMapper.selectOne(
                new LambdaQueryWrapper<UserCharacterRelation>()
                        .eq(UserCharacterRelation::getUserId, userId)
                        .eq(UserCharacterRelation::getCharacterId, characterId)
                        .ne(UserCharacterRelation::getStatus, "CANCELLED"));

        boolean hasRelation = relation != null;
        String relationStatus = hasRelation ? relation.getStatus() : null;
        String customNickname = hasRelation ? relation.getNickname() : null;

        // 记忆列表（始终返回，无关系时为空列表）
        List<CharacterDetailVO.MemoryItemVO> memories = new ArrayList<>();
        if (hasRelation) {
            // 从 memory 表查询第 3 层记忆（FACT + EVENT），按 importance 降序
            List<Memory> memoryList = memoryMapper.selectList(
                    new LambdaQueryWrapper<Memory>()
                            .eq(Memory::getUserId, userId)
                            .eq(Memory::getCharacterId, characterId)
                            .eq(Memory::getIsDeleted, false)
                            .ne(Memory::getMemoryType, "SUMMARY") // 排除第2层摘要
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
        }

        // 从 cardJson（CharacterCardDTO）中解析 background 字段作为"关于他"
        String backstory = null;
        CharacterCardDTO card = c.getCardJson();
        if (card != null && card.getBackground() != null) {
            backstory = card.getBackground();
        }

        return CharacterDetailVO.builder()
                .id(c.getId())
                .name(c.getName())
                .type(c.getType())
                .age(c.getAge())
                .occupation(c.getOccupation())
                .oneLiner(c.getTagline())
                .avatarColor(c.getAvatarColor())
                .location(c.getLocation())
                .backstory(backstory)
                .cardJson(card)
                .relationStatus(relationStatus)
                .customNickname(customNickname)
                .memories(memories)
                .build();
    }

    // ===== T3-03: 角色状态文案 =====

    @Override
    public Map<String, String> getCharacterStatus(Long userId, Long characterId) {
        // 检查关系状态
        UserCharacterRelation relation = relationMapper.selectOne(
                new LambdaQueryWrapper<UserCharacterRelation>()
                        .eq(UserCharacterRelation::getUserId, userId)
                        .eq(UserCharacterRelation::getCharacterId, characterId)
                        .ne(UserCharacterRelation::getStatus, "CANCELLED"));

        String relationStatus = relation != null ? relation.getStatus() : "browsing";
        String timePeriod = getTimePeriod();

        // 查询状态文案
        CharacterStatusText statusText = statusTextMapper.selectOne(
                new LambdaQueryWrapper<CharacterStatusText>()
                        .eq(CharacterStatusText::getCharacterId, characterId)
                        .eq(CharacterStatusText::getRelationStatus, relationStatus)
                        .eq(CharacterStatusText::getTimePeriod, timePeriod));

        String statusTextStr = statusText != null ? statusText.getStatusText()
                : characterMapper.selectById(characterId).getDefaultStatus();
        String atmosphereText = statusText != null ? statusText.getAtmosphereText() : null;

        Map<String, String> result = new java.util.LinkedHashMap<>();
        result.put("characterId", characterId.toString());
        result.put("statusText", statusTextStr);
        if (atmosphereText != null) {
            result.put("atmosphereText", atmosphereText);
        }
        return result;
    }

    private String getTimePeriod() {
        int hour = java.time.LocalTime.now(java.time.ZoneId.of("Asia/Shanghai")).getHour();
        if (hour >= 6 && hour < 12) return "morning";
        if (hour >= 12 && hour < 18) return "afternoon";
        if (hour >= 18 && hour < 22) return "evening";
        return "night";
    }
}
