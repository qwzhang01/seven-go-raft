package com.yuexia.entity;

import com.baomidou.mybatisplus.annotation.*;
import lombok.*;
import java.time.LocalDateTime;

@Data
@NoArgsConstructor
@AllArgsConstructor
@Builder
@TableName("chat_messages")
public class ChatMessage {

    @TableId(type = IdType.AUTO)
    private Long id;

    /** 会话ID */
    private Long sessionId;

    /** 消息角色：USER / ASSISTANT */
    private String role;

    /** 消息内容 */
    private String content;

    /** 消耗Token数 */
    private Integer tokensUsed;

    /** 创建时间 */
    @TableField(fill = FieldFill.INSERT)
    private LocalDateTime createdAt;

    // ===== 扩展字段 =====

    /** 是否为动作描述（「」外的叙述部分） */
    @Builder.Default
    private Boolean isAction = false;

    /** 是否为重新生成消息 */
    @Builder.Default
    private Boolean isRegenerated = false;

    /** 消息状态：sent / pending / failed */
    @Builder.Default
    private String status = "sent";

    /** 重新生成前的原消息ID */
    private Long originalMessageId;

    /** 举报原因 */
    private String reportReason;

    /** 软删除标记 */
    @Builder.Default
    @TableField(fill = FieldFill.INSERT)
    private Boolean isDeleted = false;

    /** 创建人 ID */
    @TableField(fill = FieldFill.INSERT)
    private String createdBy;

    /** 更新人 ID */
    @TableField(fill = FieldFill.INSERT_UPDATE)
    private String updatedBy;

    /** 更新时间 */
    @TableField(fill = FieldFill.INSERT_UPDATE)
    private LocalDateTime updatedAt;
}
