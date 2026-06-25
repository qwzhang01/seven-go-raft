package com.yuexia.dto;

import com.fasterxml.jackson.annotation.JsonInclude;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

/**
 * 用户设置 VO
 * 对齐 api-design.md 12.1 出参
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
@JsonInclude(JsonInclude.Include.NON_NULL)
public class UserSettingsVO {

    private NotificationSettingsVO notifications;
    private PrivacySettingsVO privacy;
    private AccountInfoVO account;
}
