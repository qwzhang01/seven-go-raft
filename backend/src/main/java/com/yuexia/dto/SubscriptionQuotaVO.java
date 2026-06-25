package com.yuexia.dto;

import com.fasterxml.jackson.annotation.JsonInclude;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

/**
 * 订阅配额 VO（免费用户）
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
@JsonInclude(JsonInclude.Include.NON_NULL)
public class SubscriptionQuotaVO {

    /** 每日消息上限 */
    private Integer dailyMessageLimit;

    /** 今日已用消息数 */
    private Integer dailyMessageUsed;

    /** 免费关系上限 */
    private Integer maxFreeRelations;
}
