package com.yuexia.entity;

import com.baomidou.mybatisplus.annotation.*;
import com.yuexia.dto.CharacterCardDTO;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDateTime;

@Data
@NoArgsConstructor
@AllArgsConstructor
@Builder
@TableName(value = "characters", autoResultMap = true)
public class Character {

    @TableId(type = IdType.AUTO)
    private Long id;

    /**
     * 角色名称
     */
    private String name;

    /**
     * 角色类型：BARISTA / MUSICIAN / REGULAR / WRITER
     */
    private String type;

    /**
     * 角色身份描述
     */
    private String role;

    /**
     * 角色口头禅/标语
     */
    private String tagline;

    /**
     * 角色一句话描述（如：吧台后面那个话不多的咖啡师）
     */
    private String oneLiner;

    /**
     * 角色头像颜色（如：#8B4513）
     */
    private String avatarColor;

    /**
     * 角色年龄（显示用）
     */
    private Integer age;

    /**
     * 角色职业（如：咖啡师/作家/音乐人）
     */
    private String occupation;

    /**
     * 角色首条消息文案（如：你好，坐吧台还是角落？）
     */
    private String firstMessage;

    /**
     * 角色在场景中的位置（如：吧台、角落卡座、窗边小木台）
     */
    private String location;

    /**
     * 角色默认状态描述（如：正在手冲咖啡，水柱匀速绕圈）
     */
    private String defaultStatus;

    /**
     * 角色卡完整 JSON（数据库JSON列）
     * <p>
     * 使用 JacksonTypeHandler 自动完成 JSON ↔ CharacterCardDTO 的序列化/反序列化。
     * 需配合 @TableName(autoResultMap = true) 使用。
     *
     * @see CharacterCardDTO
     */
    @TableField(typeHandler = com.baomidou.mybatisplus.extension.handlers.JacksonTypeHandler.class)
    private CharacterCardDTO cardJson;

    /**
     * System Prompt 完整文本
     */
    private String systemPrompt;

    /**
     * 角色所属场景 ID
     */
    private Long sceneId;

    /**
     * 关系可用性（available/unavailable）
     */
    private String relationAvailability;

    /**
     * 排序权重
     */
    private Integer sortOrder;

    /**
     * 是否启用
     */
    private Boolean enabled;

    /**
     * 创建人 ID
     */
    @TableField(fill = FieldFill.INSERT)
    private String createdBy;

    /**
     * 更新人 ID
     */
    @TableField(fill = FieldFill.INSERT_UPDATE)
    private String updatedBy;

    /**
     * 软删除标记
     */
    @Builder.Default
    @TableField(fill = FieldFill.INSERT)
    private Boolean isDeleted = false;

    /**
     * 创建时间
     */
    @TableField(fill = FieldFill.INSERT)
    private LocalDateTime createdAt;

    /**
     * 更新时间
     */
    @TableField(fill = FieldFill.INSERT_UPDATE)
    private LocalDateTime updatedAt;
}
