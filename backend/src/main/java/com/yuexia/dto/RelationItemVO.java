package com.yuexia.dto;

import com.fasterxml.jackson.annotation.JsonInclude;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

/**
 * 关系列表项 VO
 * 对齐 api-design.md 9.2 出参
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
@JsonInclude(JsonInclude.Include.NON_NULL)
public class RelationItemVO {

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
    private String lastMessage;
    private String lastMessageAt;
}
