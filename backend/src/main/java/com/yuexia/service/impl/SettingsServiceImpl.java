package com.yuexia.service.impl;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.yuexia.dto.*;
import com.yuexia.entity.User;
import com.yuexia.entity.UserSettings;
import com.yuexia.mapper.UserMapper;
import com.yuexia.mapper.UserSettingsMapper;
import com.yuexia.service.SettingsService;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;

@Slf4j
@Service
@RequiredArgsConstructor
public class SettingsServiceImpl implements SettingsService {

    private final UserSettingsMapper settingsMapper;
    private final UserMapper userMapper;

    @Override
    public UserSettingsVO getSettings(Long userId) {
        UserSettings settings = getOrCreateSettings(userId);
        User user = userMapper.selectById(userId);

        return UserSettingsVO.builder()
                .notifications(NotificationSettingsVO.builder()
                        .pushEnabled(settings.getNotificationPushEnabled())
                        .newMessage(settings.getNotificationNewMessage())
                        .characterProactive(settings.getNotificationCharacterProactive())
                        .relationshipUpdate(settings.getNotificationRelationshipUpdate())
                        .subscriptionAlerts(settings.getNotificationSubscriptionAlerts())
                        .marketing(settings.getNotificationMarketing())
                        .soundEnabled(settings.getNotificationSoundEnabled())
                        .vibrationEnabled(settings.getNotificationVibrationEnabled())
                        .quietHoursEnabled(settings.getQuietHoursEnabled())
                        .quietHoursStart(settings.getQuietHoursStart())
                        .quietHoursEnd(settings.getQuietHoursEnd())
                        .build())
                .privacy(PrivacySettingsVO.builder()
                        .dataCollection(settings.getPrivacyDataCollection())
                        .personalizedRecommendation(settings.getPrivacyPersonalizedRecommendation())
                        .build())
                .account(AccountInfoVO.builder()
                        .hasPhone(user.getPhone() != null && !user.getPhone().isEmpty())
                        .phone(user.getPhone() != null ? maskPhone(user.getPhone()) : null)
                        .hasPassword(user.getHasPassword() != null && user.getHasPassword())
                        .wechatBound(user.getWechatBound() != null && user.getWechatBound())
                        .build())
                .build();
    }

    @Override
    public NotificationSettingsVO updateNotificationSettings(Long userId, UpdateNotificationSettingsRequest request) {
        UserSettings settings = getOrCreateSettings(userId);

        if (request.getPushEnabled() != null) settings.setNotificationPushEnabled(request.getPushEnabled());
        if (request.getNewMessage() != null) settings.setNotificationNewMessage(request.getNewMessage());
        if (request.getCharacterProactive() != null) settings.setNotificationCharacterProactive(request.getCharacterProactive());
        if (request.getRelationshipUpdate() != null) settings.setNotificationRelationshipUpdate(request.getRelationshipUpdate());
        if (request.getSubscriptionAlerts() != null) settings.setNotificationSubscriptionAlerts(request.getSubscriptionAlerts());
        if (request.getMarketing() != null) settings.setNotificationMarketing(request.getMarketing());
        if (request.getSoundEnabled() != null) settings.setNotificationSoundEnabled(request.getSoundEnabled());
        if (request.getVibrationEnabled() != null) settings.setNotificationVibrationEnabled(request.getVibrationEnabled());
        if (request.getQuietHoursEnabled() != null) settings.setQuietHoursEnabled(request.getQuietHoursEnabled());
        if (request.getQuietHoursStart() != null) settings.setQuietHoursStart(request.getQuietHoursStart());
        if (request.getQuietHoursEnd() != null) settings.setQuietHoursEnd(request.getQuietHoursEnd());

        settingsMapper.updateById(settings);

        return NotificationSettingsVO.builder()
                .pushEnabled(settings.getNotificationPushEnabled())
                .newMessage(settings.getNotificationNewMessage())
                .characterProactive(settings.getNotificationCharacterProactive())
                .relationshipUpdate(settings.getNotificationRelationshipUpdate())
                .subscriptionAlerts(settings.getNotificationSubscriptionAlerts())
                .marketing(settings.getNotificationMarketing())
                .soundEnabled(settings.getNotificationSoundEnabled())
                .vibrationEnabled(settings.getNotificationVibrationEnabled())
                .quietHoursEnabled(settings.getQuietHoursEnabled())
                .quietHoursStart(settings.getQuietHoursStart())
                .quietHoursEnd(settings.getQuietHoursEnd())
                .build();
    }

    @Override
    public PrivacySettingsVO updatePrivacySettings(Long userId, UpdatePrivacySettingsRequest request) {
        UserSettings settings = getOrCreateSettings(userId);

        if (request.getDataCollection() != null) settings.setPrivacyDataCollection(request.getDataCollection());
        if (request.getPersonalizedRecommendation() != null) settings.setPrivacyPersonalizedRecommendation(request.getPersonalizedRecommendation());

        settingsMapper.updateById(settings);

        return PrivacySettingsVO.builder()
                .dataCollection(settings.getPrivacyDataCollection())
                .personalizedRecommendation(settings.getPrivacyPersonalizedRecommendation())
                .build();
    }

    // ===== 辅助方法 =====

    private UserSettings getOrCreateSettings(Long userId) {
        UserSettings settings = settingsMapper.selectOne(
                new LambdaQueryWrapper<UserSettings>()
                        .eq(UserSettings::getUserId, userId));

        if (settings == null) {
            settings = UserSettings.builder()
                    .userId(userId)
                    .build();
            settingsMapper.insert(settings);
        }
        return settings;
    }

    private String maskPhone(String phone) {
        if (phone == null || phone.length() < 7) return phone;
        return phone.substring(0, 3) + "****" + phone.substring(phone.length() - 4);
    }
}
