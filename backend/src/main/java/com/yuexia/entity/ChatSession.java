package com.yuexia.entity;

import com.baomidou.mybatisplus.annotation.*;
import lombok.*;
import java.time.LocalDateTime;

@Data
@NoArgsConstructor
@AllArgsConstructor
@Builder
@TableName("chat_sessions")
public class ChatSession {

    @TableId(type = IdType.AUTO)
    private Long id;

    /** 用户ID */
    private Long userId;

    /** 角色ID */
    private Long characterId;

    /** 对话摘要（第2层记忆） */
    private String summary;

    /** 最后消息时间 */
    private LocalDateTime lastMessageAt;

    /** 创建时间 */
    @TableField(fill = FieldFill.INSERT)
    private LocalDateTime createdAt;

    // ===== 关联场景字段 =====

    /** 场景ID（默认1=三又咖啡馆） */
    @Builder.Default
    private Long sceneId = 1L;

    /** 场景名称 */
    private String sceneName;

    /** 场景氛围描述 */
    private String atmosphere;

    // ===== 关系与互动字段 =====

    /** 关系状态：browsing / chatting / established */
    private String relationStatus;

    /** 角色对用户的专属称呼 */
    private String customNickname;

    /** 是否首次聊天 */
    @Builder.Default
    private Boolean isFirstChat = true;

    /** 是否满足建立关系条件（≥5轮且未建立关系） */
    @Builder.Default
    private Boolean canEstablishRelation = false;

    /** 会话消息总数 */
    @Builder.Default
    private Integer messageCount = 0;

    /** 软删除标记 */
    @Builder.Default
    @TableField(fill = FieldFill.INSERT)
    private Boolean isDeleted = false;

    /** 未读消息计数 */
    @Builder.Default
    private Integer unreadCount = 0;

    /** 创建人 ID */
    @TableField(fill = FieldFill.INSERT)
    private String createdBy;

    /** 更新人 ID */
    @TableField(fill = FieldFill.INSERT_UPDATE)
    private String updatedBy;

    // ===== 审计字段 =====

    /** 更新时间 */
    @TableField(fill = FieldFill.INSERT_UPDATE)
    private LocalDateTime updatedAt;
}
