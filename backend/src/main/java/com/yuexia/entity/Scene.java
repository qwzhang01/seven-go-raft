package com.yuexia.entity;

import com.baomidou.mybatisplus.annotation.*;
import lombok.*;
import java.time.LocalDateTime;

@Data
@NoArgsConstructor
@AllArgsConstructor
@Builder
@TableName("scenes")
public class Scene {

    @TableId(type = IdType.AUTO)
    /** 场景ID */
    private Long id;

    /** 场景名称 */
    private String name;

    /** 场景氛围描述 */
    private String atmosphere;

    /** 是否启用 */
    @Builder.Default
    private Boolean enabled = true;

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
