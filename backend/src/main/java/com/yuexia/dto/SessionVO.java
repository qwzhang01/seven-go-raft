package com.yuexia.dto;

import com.fasterxml.jackson.annotation.JsonInclude;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

/**
 * 会话 VO
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
@JsonInclude(JsonInclude.Include.NON_NULL)
public class SessionVO {
    private Long id;
    private Long characterId;
    private String characterName;
    private String characterType;
    private String characterAvatarColor;
    private String characterOccupation;
    private Boolean hasRelation;
    private Integer unreadCount;
    private String lastMessage;
    private String lastMessageAt;
}
