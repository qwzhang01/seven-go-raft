package com.yuexia.dto;

import com.fasterxml.jackson.annotation.JsonInclude;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.util.List;

/**
 * 关系详情 VO
 * 对齐 api-design.md 9.3 出参
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
@JsonInclude(JsonInclude.Include.NON_NULL)
public class RelationDetailVO {

    // ===== 角色信息 =====
    private Long characterId;
    private String characterName;
    private String characterType;
    private String characterAvatarColor;
    private String characterOccupation;
    private String characterOneLiner;
    private String characterLocation;

    // ===== 关系信息 =====
    private String status;
    private String customNickname;
    private Integer intimacyLevel;
    private String establishedAt;

    // ===== 会话统计 =====
    private Integer sessionCount;
    private Integer totalMessages;

    // ===== 记忆列表 =====
    private List<CharacterDetailVO.MemoryItemVO> memories;
}
