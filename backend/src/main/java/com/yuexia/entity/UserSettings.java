package com.yuexia.entity;

import com.baomidou.mybatisplus.annotation.*;
import lombok.*;
import java.time.LocalDateTime;

@Data
@NoArgsConstructor
@AllArgsConstructor
@Builder
@TableName("user_settings")
public class UserSettings {

    @TableId(type = IdType.AUTO)
    /** 设置ID */
    private Long id;

    /** 用户ID */
    private Long userId;

    // ===== 通知总开关 =====

    /** 允许推送通知 */
    @Builder.Default
    private Boolean notificationPushEnabled = true;

    // ===== 通知设置 =====

    /** 新消息通知 */
    @Builder.Default
    private Boolean notificationNewMessage = true;

    /** 角色主动联系通知 */
    @Builder.Default
    private Boolean notificationCharacterProactive = true;

    /** 关系变更通知 */
    @Builder.Default
    private Boolean notificationRelationshipUpdate = true;

    /** 订阅相关通知 */
    @Builder.Default
    private Boolean notificationSubscriptionAlerts = true;

    /** 营销通知 */
    @Builder.Default
    private Boolean notificationMarketing = false;

    // ===== 提醒方式 =====

    /** 声音提醒 */
    @Builder.Default
    private Boolean notificationSoundEnabled = true;

    /** 震动提醒 */
    @Builder.Default
    private Boolean notificationVibrationEnabled = true;

    // ===== 免打扰 =====

    /** 免打扰时段开关 */
    @Builder.Default
    private Boolean quietHoursEnabled = false;

    /** 免打扰开始时间（HH:mm） */
    @Builder.Default
    private String quietHoursStart = "22:00";

    /** 免打扰结束时间（HH:mm） */
    @Builder.Default
    private String quietHoursEnd = "08:00";

    // ===== 隐私设置 =====

    /** 允许数据收集 */
    @Builder.Default
    private Boolean privacyDataCollection = true;

    /** 允许个性化推荐 */
    @Builder.Default
    private Boolean privacyPersonalizedRecommendation = true;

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

    // ===== 审计 =====

    /** 创建时间 */
    @TableField(fill = FieldFill.INSERT)
    private LocalDateTime createdAt;

    /** 更新时间 */
    @TableField(fill = FieldFill.INSERT_UPDATE)
    private LocalDateTime updatedAt;
}
