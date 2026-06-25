package com.yuexia.dto;

import com.fasterxml.jackson.annotation.JsonInclude;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

/**
 * 订单 VO
 * 对齐 api-design.md 11.2 出参
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
@JsonInclude(JsonInclude.Include.NON_NULL)
public class OrderVO {

    private Long id;
    private String orderId;
    private String planType;
    private Integer amount;
    private String status;
    private String paymentParams;
    private String createdAt;
    private String expiredAt;
}
