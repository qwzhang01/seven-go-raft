package com.yuexia.dto;

import com.fasterxml.jackson.annotation.JsonInclude;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

/**
 * 订阅状态 VO
 * 对齐 api-design.md 11.1 出参
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
@JsonInclude(JsonInclude.Include.NON_NULL)
public class SubscriptionStatusVO {

    /** 是否付费用户 */
    private Boolean isPremium;

    /** 套餐层级：free / premium */
    private String tier;

    /** 套餐名称（付费用户） */
    private String planName;

    /** 订阅开始时间（付费用户） */
    private String startedAt;

    /** 到期时间（付费用户） */
    private String expiresAt;

    /** 是否自动续费（付费用户） */
    private Boolean autoRenew;

    /** 剩余天数（付费用户） */
    private Integer daysRemaining;

    /** 功能特性（付费用户） */
    private SubscriptionFeaturesVO features;

    /** 配额信息（免费用户） */
    private SubscriptionQuotaVO quota;
}
