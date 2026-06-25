package com.yuexia.entity;

import com.baomidou.mybatisplus.annotation.*;
import lombok.*;

import java.time.LocalDateTime;

@Data
@NoArgsConstructor
@AllArgsConstructor
@Builder
@TableName("character_status_texts")
public class CharacterStatusText {

    @TableId(type = IdType.AUTO)
    /** 记录ID */
    private Long id;

    /** 角色ID */
    private Long characterId;

    /** 关系状态：browsing / chatting / established */
    private String relationStatus;

    /** 时段：morning / afternoon / evening / night */
    private String timePeriod;

    /** 状态文案 */
    private String statusText;

    /** 氛围文案 */
    private String atmosphereText;

    /** 排序权重 */
    @Builder.Default
    private Integer sortOrder = 0;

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
