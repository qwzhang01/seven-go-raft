package com.yuexia.dto;

import com.fasterxml.jackson.annotation.JsonInclude;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

/**
 * 记忆条目 VO
 * 对齐 api-design.md 10.1 出参
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
@JsonInclude(JsonInclude.Include.NON_NULL)
public class MemoryItemVO {

    private Long id;
    private String content;
    private String category;
    private Integer importance;
    private Boolean isUserEdited;
    private String createdAt;
    private String updatedAt;
}
