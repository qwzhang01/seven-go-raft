package com.yuexia.dto;

import com.fasterxml.jackson.annotation.JsonInclude;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

/**
 * 会话列表项 VO
 * 对齐 api-design.md 7.1 出参
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
@JsonInclude(JsonInclude.Include.NON_NULL)
public class SessionListItemVO {

    // ===== 会话信息 =====
    private Long id;
    private Long characterId;
    private String characterName;
    private String characterType;
    private String characterAvatarColor;
    private String characterOccupation;
    private Boolean hasRelation;

    // ===== 会话信息 =====
    private Integer unreadCount;
    private String lastMessage;
    private String lastMessageAt;
}
