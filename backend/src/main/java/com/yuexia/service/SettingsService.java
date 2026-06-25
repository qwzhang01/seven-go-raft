package com.yuexia.service;

import com.yuexia.dto.*;

public interface SettingsService {

    /**
     * T9-01: 获取用户设置
     */
    UserSettingsVO getSettings(Long userId);

    /**
     * T9-02: 更新通知设置
     */
    NotificationSettingsVO updateNotificationSettings(Long userId, UpdateNotificationSettingsRequest request);

    /**
     * T9-03: 更新隐私设置
     */
    PrivacySettingsVO updatePrivacySettings(Long userId, UpdatePrivacySettingsRequest request);
}
