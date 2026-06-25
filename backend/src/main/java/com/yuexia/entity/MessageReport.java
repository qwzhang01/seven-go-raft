package com.yuexia.entity;

import com.baomidou.mybatisplus.annotation.*;
import lombok.*;

import java.time.LocalDateTime;

/**
 * 消息举报实体
 */
@Data
@NoArgsConstructor
@AllArgsConstructor
@Builder
@TableName("message_reports")
public class MessageReport {

    @TableId(type = IdType.AUTO)
    /** 举报ID */
    private Long id;

    /** 举报人ID */
    private Long userId;

    /** 被举报的消息ID */
    private Long messageId;

    /** 会话ID */
    private Long sessionId;

    /** 举报原因：inappropriate / harmful / spam / other */
    private String reason;

    /** 举报详情（可选） */
    private String detail;

    /** 处理状态：pending / reviewed / resolved / dismissed */
    @Builder.Default
    private String status = "pending";

    /** 创建人 ID */
    @TableField(fill = FieldFill.INSERT)
    private String createdBy;

    /** 更新人 ID */
    @TableField(fill = FieldFill.INSERT_UPDATE)
    private String updatedBy;

    /** 软删除标记 */
    @Builder.Default
    @TableField(fill = FieldFill.INSERT)
    private Boolean isDeleted = false;

    /** 创建时间 */
    @TableField(fill = FieldFill.INSERT)
    private LocalDateTime createdAt;

    /** 更新时间 */
    @TableField(fill = FieldFill.INSERT_UPDATE)
    private LocalDateTime updatedAt;
}
