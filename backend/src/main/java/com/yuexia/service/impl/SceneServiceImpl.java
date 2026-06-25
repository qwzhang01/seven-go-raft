package com.yuexia.service.impl;

import com.yuexia.dto.CharacterListItemVO;
import com.yuexia.dto.SceneCharactersVO;
import com.yuexia.dto.SceneVO;
import com.yuexia.service.SceneService;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;

import java.util.ArrayList;
import java.util.List;

@Slf4j
@Service
@RequiredArgsConstructor
public class SceneServiceImpl implements SceneService {

    private final com.yuexia.mapper.SceneMapper sceneMapper;
    private final com.yuexia.mapper.CharacterMapper characterMapper;
    private final com.yuexia.mapper.UserCharacterRelationMapper relationMapper;
    private final com.yuexia.mapper.ChatSessionMapper chatSessionMapper;
    private final com.yuexia.mapper.CharacterStatusTextMapper statusTextMapper;

    @Override
    public SceneCharactersVO getSceneCharacters(Long userId, Long sceneId) {
        if(sceneId == 0L){
            sceneId = 1L;
        }
        // 获取场景信息
        com.yuexia.entity.Scene scene = sceneMapper.selectById(sceneId);
        SceneVO sceneVO = SceneVO.builder()
                .id(scene.getId())
                .name(scene.getName())
                .atmosphere(scene.getAtmosphere())
                .build();

        // 获取场景中的角色
        List<com.yuexia.entity.Character> characters = characterMapper.selectList(
                new com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper<com.yuexia.entity.Character>()
                        .eq(com.yuexia.entity.Character::getEnabled, true)
                        .orderByAsc(com.yuexia.entity.Character::getSortOrder));

        List<CharacterListItemVO> characterItems = new ArrayList<>();
        for (com.yuexia.entity.Character c : characters) {
            // 检查是否已建立关系
            Long relationCount = relationMapper.selectCount(
                    new com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper<com.yuexia.entity.UserCharacterRelation>()
                            .eq(com.yuexia.entity.UserCharacterRelation::getUserId, userId)
                            .eq(com.yuexia.entity.UserCharacterRelation::getCharacterId, c.getId())
                            .ne(com.yuexia.entity.UserCharacterRelation::getStatus, "CANCELLED"));
            boolean hasRelation = relationCount > 0;

            // 检查是否有未读消息
            Long unreadCount = chatSessionMapper.selectCount(
                    new com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper<com.yuexia.entity.ChatSession>()
                            .eq(com.yuexia.entity.ChatSession::getCharacterId, c.getId())
                            .eq(com.yuexia.entity.ChatSession::getUserId, userId)
                            .gt(com.yuexia.entity.ChatSession::getUnreadCount, 0)
                            .eq(com.yuexia.entity.ChatSession::getIsDeleted, false));
            boolean hasUnread = unreadCount > 0;

            // 获取角色状态文案
            String timePeriod = getTimePeriod();
            String relationStatus = hasRelation ? "established" : "browsing";
            com.yuexia.entity.CharacterStatusText statusText = statusTextMapper.selectOne(
                    new com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper<com.yuexia.entity.CharacterStatusText>()
                            .eq(com.yuexia.entity.CharacterStatusText::getCharacterId, c.getId())
                            .eq(com.yuexia.entity.CharacterStatusText::getRelationStatus, relationStatus)
                            .eq(com.yuexia.entity.CharacterStatusText::getTimePeriod, timePeriod));
            String statusTextStr = statusText != null ? statusText.getStatusText() : c.getDefaultStatus();

            // 获取最近会话 ID
            com.yuexia.entity.ChatSession lastSession = chatSessionMapper.selectOne(
                    new com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper<com.yuexia.entity.ChatSession>()
                            .eq(com.yuexia.entity.ChatSession::getCharacterId, c.getId())
                            .eq(com.yuexia.entity.ChatSession::getUserId, userId)
                            .eq(com.yuexia.entity.ChatSession::getIsDeleted, false)
                            .orderByDesc(com.yuexia.entity.ChatSession::getCreatedAt)
                            .last("LIMIT 1"));
            Long lastSessionId = lastSession != null ? lastSession.getId() : null;

            CharacterListItemVO item = CharacterListItemVO.builder()
                    .id(c.getId())
                    .name(c.getName())
                    .type(c.getType())
                    .age(c.getAge())
                    .occupation(c.getOccupation())
                    .oneLiner(c.getTagline())
                    .avatarColor(c.getAvatarColor())
                    .location(c.getLocation())
                    .hasRelation(hasRelation)
                    .hasUnread(hasUnread)
                    .statusText(statusTextStr)
                    .lastSessionId(lastSessionId)
                    .build();
            characterItems.add(item);
        }

        return SceneCharactersVO.builder()
                .scene(sceneVO)
                .characters(characterItems)
                .build();
    }

    private String getTimePeriod() {
        int hour = java.time.LocalTime.now().getHour();
        if (hour >= 6 && hour < 12) return "morning";
        if (hour >= 12 && hour < 18) return "afternoon";
        if (hour >= 18 && hour < 22) return "evening";
        return "night";
    }
}
