package com.yuexia.service.impl;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.yuexia.dto.RegisterPushTokenRequest;
import com.yuexia.entity.PushToken;
import com.yuexia.mapper.PushTokenMapper;
import com.yuexia.service.PushService;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;

import java.time.LocalDateTime;

@Slf4j
@Service
@RequiredArgsConstructor
public class PushServiceImpl implements PushService {

    private final PushTokenMapper pushTokenMapper;

    @Override
    public void registerPushToken(Long userId, RegisterPushTokenRequest request) {
        // 同一设备只保留最新 Token
        PushToken existing = pushTokenMapper.selectOne(
                new LambdaQueryWrapper<PushToken>()
                        .eq(PushToken::getDeviceId, request.getDeviceId())
                        .eq(PushToken::getUserId, userId));

        if (existing != null) {
            existing.setToken(request.getToken());
            existing.setPlatform(request.getPlatform());
            existing.setUpdatedAt(LocalDateTime.now());
            pushTokenMapper.updateById(existing);
        } else {
            PushToken pushToken = PushToken.builder()
                    .userId(userId)
                    .token(request.getToken())
                    .platform(request.getPlatform())
                    .deviceId(request.getDeviceId())
                    .build();
            pushTokenMapper.insert(pushToken);
        }

        log.info("Push token registered: userId={}, platform={}, deviceId={}", userId, request.getPlatform(), request.getDeviceId());
    }
}
