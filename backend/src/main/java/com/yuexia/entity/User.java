package com.yuexia.entity;

import com.baomidou.mybatisplus.annotation.*;
import lombok.*;
import java.time.LocalDate;
import java.time.LocalDateTime;

@Data
@NoArgsConstructor
@AllArgsConstructor
@Builder
@TableName("users")
public class User {

    @TableId(type = IdType.AUTO)
    /** 用户ID */
    private Long id;

    /** 微信openid */
    private String openid;

    /** 微信unionid */
    private String unionid;

    /** 昵称 */
    private String nickname;

    /** 头像URL */
    private String avatarUrl;

    /** 订阅类型：FREE / MONTHLY / QUARTERLY */
    private String subscriptionType;

    /** 订阅过期时间 */
    private LocalDateTime subscriptionExpiresAt;

    /** 今日已发消息数，每天零点重置 */
    private Integer todayMessageCount;

    // ===== 新增字段（V2 迁移） =====

    /** 手机号（可选绑定） */
    private String phone;

    /** 性别：unset / male / female / other */
    private String gender;

    /** 生日 */
    private LocalDate birthday;

    /** 个人简介（最长200字） */
    private String bio;

    /** 是否已设置密码 */
    private Boolean hasPassword;

    /** 是否已绑定微信 */
    private Boolean wechatBound;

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

    // ===== 审计字段 =====

    /** 创建时间 */
    @TableField(fill = FieldFill.INSERT)
    private LocalDateTime createdAt;

    /** 更新时间 */
    @TableField(fill = FieldFill.INSERT_UPDATE)
    private LocalDateTime updatedAt;
}