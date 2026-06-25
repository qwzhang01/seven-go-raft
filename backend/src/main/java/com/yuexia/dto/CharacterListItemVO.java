package com.yuexia.dto;

import com.fasterxml.jackson.annotation.JsonInclude;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

/**
 * 场景角色列表项 VO
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
@JsonInclude(JsonInclude.Include.NON_NULL)
public class CharacterListItemVO {

    // ===== 基础信息 =====
    private Long id;
    private String name;
    private String type;
    private Integer age;
    private String occupation;
    private String oneLiner;
    private String avatarColor;
    private String location;

    // ===== 关系信息 =====
    private Boolean hasRelation;

    // ===== 未读信息 =====
    private Boolean hasUnread;

    // ===== 状态文案 =====
    private String statusText;

    // ===== 最近会话 =====
    private Long lastSessionId;
}
