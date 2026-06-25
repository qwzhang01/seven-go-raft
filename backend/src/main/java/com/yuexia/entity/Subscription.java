package com.yuexia.entity;

import com.baomidou.mybatisplus.annotation.*;
import lombok.*;
import java.time.LocalDateTime;

@Data
@NoArgsConstructor
@AllArgsConstructor
@Builder
@TableName("subscriptions")
public class Subscription {

    @TableId(type = IdType.AUTO)
    /** 订阅ID */
    private Long id;

    /** 用户ID */
    private Long userId;

    /** 套餐：MONTHLY / QUARTERLY / ESTABLISH_RELATION */
    private String plan;

    /** 金额（分） */
    /** 金额（单位：分，1元=100分） */
    private Integer amount;

    /** 订阅开始时间 */
    private LocalDateTime startedAt;

    /** 订阅过期时间 */
    private LocalDateTime expiresAt;

    /** 是否自动续费 */
    @Builder.Default
    private Boolean autoRenew = false;

    /** 关联订单号 */
    private String orderId;

    /** 支付方式：wechat / alipay */
    private String paymentMethod;

    /** 支付参数（预下单返回的参数JSON，数据库JSON列，由应用层初始化为{}） */
    @TableField(typeHandler = com.baomidou.mybatisplus.extension.handlers.JacksonTypeHandler.class)
    private String paymentParams;

    /** 支付交易号 */
    private String transactionId;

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

    /** 创建时间 */
    @TableField(fill = FieldFill.INSERT)
    private LocalDateTime createdAt;

    /** 更新时间 */
    @TableField(fill = FieldFill.INSERT_UPDATE)
    private LocalDateTime updatedAt;
}
