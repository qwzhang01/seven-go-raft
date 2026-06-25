package com.yuexia.entity;

import com.baomidou.mybatisplus.annotation.*;
import lombok.*;
import java.time.LocalDateTime;

@Data
@NoArgsConstructor
@AllArgsConstructor
@Builder
@TableName("memories")
public class Memory {

    @TableId(type = IdType.AUTO)
    /** 记忆ID */
    private Long id;

    /** 用户ID */
    private Long userId;

    /** 角色ID */
    private Long characterId;

    /** 记忆类型：SUMMARY / FACT / EVENT */
    private String memoryType;

    /** 记忆内容 */
    private String content;

    /** 重要性 0-10，决定是否注入Prompt */
    private Integer importance;

    /** 分类：称呼 / 习惯 / 事件 / 人物 */
    @Builder.Default
    private String category = "习惯";

    /** 是否用户手动编辑（优先级高于AI提取） */
    @Builder.Default
    private Boolean isUserEdited = false;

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

    /** 最后更新时间 */
    @TableField(fill = FieldFill.INSERT_UPDATE)
    private LocalDateTime updatedAt;

    /** 创建时间 */
    @TableField(fill = FieldFill.INSERT)
    private LocalDateTime createdAt;
}
