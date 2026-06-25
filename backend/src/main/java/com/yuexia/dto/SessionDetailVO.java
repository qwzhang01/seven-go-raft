package com.yuexia.dto;

import com.fasterxml.jackson.annotation.JsonInclude;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

/**
 * 会话详情 VO
 * 对齐 api-design.md 7.3 出参
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
@JsonInclude(JsonInclude.Include.NON_NULL)
public class SessionDetailVO {

    // ===== 会话基础信息 =====
    private Long id;
    private Long characterId;
    private String characterName;
    private String characterType;
    private String characterAvatarColor;
    private String characterOccupation;
    private String characterOneLiner;
    private String characterLocation;

    // ===== 场景信息 =====
    private Long sceneId;
    private String sceneName;
    private String atmosphere;

    // ===== 关系信息 =====
    private String relationStatus;
    private String customNickname;
    private Boolean canEstablishRelation;

    // ===== 会话统计 =====
    private Integer messageCount;

    // ===== 记忆（仅已建立关系时返回）=====
    private java.util.List<CharacterDetailVO.MemoryItemVO> memories;

    // ===== 摘要（仅已建立关系时返回）=====
    private String summary;
}
