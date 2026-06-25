package com.yuexia.entity;

import com.baomidou.mybatisplus.annotation.*;
import lombok.*;
import java.time.LocalDateTime;

@Data
@NoArgsConstructor
@AllArgsConstructor
@Builder
@TableName("orders")
public class Order {

    @TableId(type = IdType.AUTO)
    private Long id;

    /** 用户ID */
    private Long userId;

    /** 订单号（唯一） */
    private String orderId;

    /** 套餐类型：monthly / quarterly / relation */
    private String planType;

    /** 金额（分） */
    /** 金额（单位：分，1元=100分） */
    private Integer amount;

    /** 支付方式：wechat / alipay */
    private String paymentMethod;

    /** 支付参数（预下单返回JSON，数据库JSON列，由应用层初始化为{}） */
    @TableField(typeHandler = com.baomidou.mybatisplus.extension.handlers.JacksonTypeHandler.class)
    private String paymentParams;

    /** 支付交易号 */
    private String transactionId;

    /** 订单状态：PENDING / PAID / EXPIRED / CANCELLED */
    @Builder.Default
    private String status = "PENDING";

    /** 角色ID（仅relation套餐） */
    private Long characterId;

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

    /** 支付时间 */
    private LocalDateTime paidAt;

    /** 过期时间 */
    private LocalDateTime expiredAt;
}
