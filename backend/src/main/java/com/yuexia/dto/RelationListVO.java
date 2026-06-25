package com.yuexia.dto;

import com.fasterxml.jackson.annotation.JsonInclude;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.util.List;

/**
 * 关系列表 VO
 * 对齐 api-design.md 9.2 出参
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
@JsonInclude(JsonInclude.Include.NON_NULL)
public class RelationListVO {

    private List<RelationItemVO> relations;
    private Integer maxFreeRelations;
    private Boolean canEstablishMore;
}
