package com.yuexia.dto;

import com.fasterxml.jackson.annotation.JsonInclude;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

/**
 * 订阅功能特性 VO
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
@JsonInclude(JsonInclude.Include.NON_NULL)
public class SubscriptionFeaturesVO {

    private Boolean unlimitedMessages;
    private Boolean highQualityModel;
    private Boolean unlimitedRelations;
    private Boolean deepMemory;
    private Boolean priorityResponse;
}
