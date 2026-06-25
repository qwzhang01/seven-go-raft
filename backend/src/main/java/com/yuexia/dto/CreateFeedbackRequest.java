package com.yuexia.dto;

import com.fasterxml.jackson.annotation.JsonInclude;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

/**
 * 提交反馈请求 DTO
 */
@Data
@NoArgsConstructor
@AllArgsConstructor
@Builder
@JsonInclude(JsonInclude.Include.NON_NULL)
public class CreateFeedbackRequest {

    /** bug / feature / content_report / other */
    private String category;

    /** 反馈内容 */
    private String content;

    /** 联系方式（可选） */
    private String contact;
}
