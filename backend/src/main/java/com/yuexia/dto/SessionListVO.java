package com.yuexia.dto;

import com.fasterxml.jackson.annotation.JsonInclude;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.util.List;

/**
 * 会话列表分页 VO
 * 对齐 api-design.md 7.1 出参
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
@JsonInclude(JsonInclude.Include.NON_NULL)
public class SessionListVO {

    private List<SessionListItemVO> items;
    private Long total;
    private Integer page;
    private Integer pageSize;
    private Boolean hasMore;
}
