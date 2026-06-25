package com.yuexia.dto;

import com.fasterxml.jackson.annotation.JsonInclude;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.util.List;

/**
 * 套餐列表项 VO
 * 用于 GET /v1/subscriptions/plans 返回
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
@JsonInclude(JsonInclude.Include.NON_NULL)
public class SubscriptionPlanVO {

    /** 套餐标识（如 monthly, quarterly） */
    private String id;

    /** 套餐显示名称 */
    private String displayName;

    /** 价格（单位：分） */
    private Integer priceInCents;

    /** 价格显示文本（如 "¥29/月"） */
    private String priceDisplay;

    /** 月均价格显示文本（如 "¥23/月"） */
    private String monthlyPriceDisplay;

    /** 功能列表 */
    private List<String> features;

    /** 是否推荐 */
    private Boolean isPopular;
}
