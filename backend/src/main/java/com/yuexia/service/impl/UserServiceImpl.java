package com.yuexia.service.impl;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.yuexia.dto.UpdateProfileRequest;
import com.yuexia.dto.UserProfileVO;
import com.yuexia.entity.ChatMessage;
import com.yuexia.entity.ChatSession;
import com.yuexia.entity.User;
import com.yuexia.entity.UserCharacterRelation;
import com.yuexia.exception.BusinessException;
import com.yuexia.exception.ErrorCode;
import com.yuexia.mapper.ChatMessageMapper;
import com.yuexia.mapper.ChatSessionMapper;
import com.yuexia.mapper.UserCharacterRelationMapper;
import com.yuexia.mapper.UserMapper;
import com.yuexia.service.SensitiveWordService;
import com.yuexia.service.UserService;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.fasterxml.jackson.databind.SerializationFeature;
import com.fasterxml.jackson.databind.node.ArrayNode;
import com.fasterxml.jackson.databind.node.ObjectNode;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.web.multipart.MultipartFile;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.List;

@Slf4j
@Service
@RequiredArgsConstructor
public class UserServiceImpl implements UserService {

    private static final int FREE_DAILY_LIMIT = 30;
    private static final long MAX_AVATAR_SIZE = 5 * 1024 * 1024; // 5MB
    private static final java.util.Set<String> ALLOWED_TYPES = java.util.Set.of("image/jpeg", "image/png", "image/webp");

    @Value("${app.upload.avatar-dir:uploads/avatars/}")
    private String avatarDir;

    private final UserMapper userMapper;
    private final UserCharacterRelationMapper relationMapper;
    private final ChatSessionMapper sessionMapper;
    private final ChatMessageMapper messageMapper;
    private final SensitiveWordService sensitiveWordService;

    @Override
    public User getOrCreateByOpenid(String openid) {
        User user = userMapper.selectOne(
                new LambdaQueryWrapper<User>().eq(User::getOpenid, openid));
        if (user == null) {
            user = User.builder()
                    .openid(openid)
                    .nickname("月下的访客")
                    .subscriptionType("FREE")
                    .todayMessageCount(0)
                    .build();
            userMapper.insert(user);
        }
        return user;
    }

    @Override
    public User getById(Long id) {
        return userMapper.selectById(id);
    }

    @Override
    public void checkDailyLimit(User user) {
        if ("FREE".equals(user.getSubscriptionType()) && user.getTodayMessageCount() >= FREE_DAILY_LIMIT) {
            throw new BusinessException(ErrorCode.MESSAGE_QUOTA_EXCEEDED,
                    "今日免费消息已达上限（" + FREE_DAILY_LIMIT + "条），开通月卡即可无限畅聊");
        }
    }

    @Override
    public String exportConversations(Long userId) {
        User user = userMapper.selectById(userId);
        if (user == null) {
            throw new BusinessException(ErrorCode.TOKEN_INVALID, "用户不存在");
        }

        ObjectMapper mapper = new ObjectMapper();
        mapper.enable(SerializationFeature.INDENT_OUTPUT);
        ObjectNode root = mapper.createObjectNode();

        // 用户基本信息
        ObjectNode userInfo = mapper.createObjectNode();
        userInfo.put("userId", user.getId());
        userInfo.put("nickname", user.getNickname());
        userInfo.put("subscriptionType", user.getSubscriptionType());
        root.set("user", userInfo);

        // 查询所有会话
        List<ChatSession> sessions = sessionMapper.selectList(
                new LambdaQueryWrapper<ChatSession>()
                        .eq(ChatSession::getUserId, userId)
                        .eq(ChatSession::getIsDeleted, false)
                        .orderByDesc(ChatSession::getLastMessageAt));

        ArrayNode sessionsArray = mapper.createArrayNode();
        for (ChatSession session : sessions) {
            ObjectNode sessionNode = mapper.createObjectNode();
            sessionNode.put("sessionId", session.getId());
            sessionNode.put("characterId", session.getCharacterId());
            sessionNode.put("lastMessageAt", session.getLastMessageAt() != null ? session.getLastMessageAt().toString() : null);

            // 查询会话消息
            List<ChatMessage> messages = messageMapper.selectList(
                    new LambdaQueryWrapper<ChatMessage>()
                            .eq(ChatMessage::getSessionId, session.getId())
                            .eq(ChatMessage::getIsDeleted, false)
                            .orderByAsc(ChatMessage::getCreatedAt));

            ArrayNode messagesArray = mapper.createArrayNode();
            for (ChatMessage msg : messages) {
                ObjectNode msgNode = mapper.createObjectNode();
                msgNode.put("id", msg.getId());
                msgNode.put("role", msg.getRole());
                msgNode.put("content", msg.getContent());
                msgNode.put("isAction", msg.getIsAction());
                msgNode.put("createdAt", msg.getCreatedAt() != null ? msg.getCreatedAt().toString() : null);
                messagesArray.add(msgNode);
            }
            sessionNode.set("messages", messagesArray);
            sessionsArray.add(sessionNode);
        }
        root.set("sessions", sessionsArray);

        // 查询关系
        List<UserCharacterRelation> relations = relationMapper.selectList(
                new LambdaQueryWrapper<UserCharacterRelation>()
                        .eq(UserCharacterRelation::getUserId, userId)
                        .ne(UserCharacterRelation::getStatus, "CANCELLED"));

        ArrayNode relationsArray = mapper.createArrayNode();
        for (UserCharacterRelation rel : relations) {
            ObjectNode relNode = mapper.createObjectNode();
            relNode.put("characterId", rel.getCharacterId());
            relNode.put("status", rel.getStatus());
            relNode.put("nickname", rel.getNickname());
            relNode.put("intimacyLevel", rel.getIntimacyLevel());
            relNode.put("establishedAt", rel.getEstablishedAt() != null ? rel.getEstablishedAt().toString() : null);
            relationsArray.add(relNode);
        }
        root.set("relations", relationsArray);

        try {
            return mapper.writeValueAsString(root);
        } catch (Exception e) {
            log.error("Failed to export conversations for userId={}", userId, e);
            throw new BusinessException(ErrorCode.THIRD_PARTY_ERROR, "数据导出失败");
        }
    }

    // ===== T2-01: 获取用户个人资料 =====

    @Override
    public UserProfileVO getUserProfile(Long userId) {
        User user = userMapper.selectById(userId);
        if (user == null) {
            throw new BusinessException(ErrorCode.TOKEN_INVALID, "用户不存在");
        }

        // 脱敏手机号
        String maskedPhone = null;
        if (user.getPhone() != null && user.getPhone().length() >= 11) {
            maskedPhone = user.getPhone().replaceAll("(\\d{3})\\d{4}(\\d{4})", "$1****$2");
        }

        // 构建消息配额
        UserProfileVO.MessageQuota quota = UserProfileVO.MessageQuota.builder()
                .dailyLimit("FREE".equals(user.getSubscriptionType()) ? FREE_DAILY_LIMIT : -1)
                .dailyUsed(user.getTodayMessageCount())
                .unlimited(!"FREE".equals(user.getSubscriptionType()))
                .build();

        // 查询关系数量
        Long relationCount = relationMapper.selectCount(
                new LambdaQueryWrapper<UserCharacterRelation>()
                        .eq(UserCharacterRelation::getUserId, userId)
                        .ne(UserCharacterRelation::getStatus, "CANCELLED"));

        return UserProfileVO.builder()
                .id(user.getId())
                .nickname(user.getNickname())
                .avatarUrl(user.getAvatarUrl())
                .gender(user.getGender())
                .birthday(user.getBirthday() != null ? user.getBirthday().toString() : null)
                .bio(user.getBio())
                .phone(maskedPhone)
                .hasPassword(user.getHasPassword())
                .wechatBound(user.getWechatBound())
                .subscriptionTier(user.getSubscriptionType())
                .subscriptionExpiresAt(user.getSubscriptionExpiresAt() != null ? user.getSubscriptionExpiresAt().toString() : null)
                .relationCount(relationCount.intValue())
                .messageQuota(quota)
                .build();
    }

    // ===== T2-02: 更新个人资料 =====

    @Override
    public UserProfileVO updateProfile(Long userId, UpdateProfileRequest request) {
        User user = userMapper.selectById(userId);
        if (user == null) {
            throw new BusinessException(ErrorCode.TOKEN_INVALID, "用户不存在");
        }

        // 只更新传入的字段
        if (request.getNickname() != null) {
            // 昵称敏感词检测
            if (sensitiveWordService.containsSensitiveWord(request.getNickname())) {
                throw new BusinessException(ErrorCode.CONTENT_MODERATION_FAILED, "昵称包含敏感词，请修改");
            }
            user.setNickname(request.getNickname());
        }
        if (request.getGender() != null) {
            user.setGender(request.getGender());
        }
        if (request.getBirthday() != null) {
            user.setBirthday(LocalDate.parse(request.getBirthday()));
        }
        if (request.getBio() != null) {
            // 简介敏感词检测
            if (sensitiveWordService.containsSensitiveWord(request.getBio())) {
                throw new BusinessException(ErrorCode.CONTENT_MODERATION_FAILED, "简介包含敏感词，请修改");
            }
            user.setBio(request.getBio());
        }

        user.setUpdatedAt(java.time.LocalDateTime.now());
        userMapper.updateById(user);
        log.info("User profile updated: userId={}", userId);

        return getUserProfile(userId);
    }

    // ===== T2-03: 上传头像 =====

    @Override
    public String uploadAvatar(Long userId, MultipartFile file) {
        // 校验文件大小
        if (file.getSize() > MAX_AVATAR_SIZE) {
            throw new BusinessException(ErrorCode.PARAM_VALIDATION_FAILED, "头像文件不能超过5MB");
        }

        // 校验文件类型
        if (!ALLOWED_TYPES.contains(file.getContentType())) {
            throw new BusinessException(ErrorCode.PARAM_VALIDATION_FAILED, "仅支持 JPG/PNG/WEBP 格式");
        }

        // 保存文件（安全生成文件名，防止 NPE 和路径遍历）
        String originalFilename = file.getOriginalFilename();
        String extension = "png"; // 默认扩展名
        if (originalFilename != null && originalFilename.contains(".")) {
            extension = originalFilename.substring(originalFilename.lastIndexOf(".") + 1).replaceAll("[^a-zA-Z0-9]", "");
            if (extension.isBlank()) extension = "png";
        }
        String filename = "avatar_" + userId + "_" + System.currentTimeMillis() + "." + extension;
        Path filePath = Paths.get(avatarDir, filename);
        try {
            Files.createDirectories(filePath.getParent());
            file.transferTo(filePath.toFile());
        } catch (IOException e) {
            throw new BusinessException(ErrorCode.THIRD_PARTY_ERROR, "头像保存失败，请重试");
        }

        // 更新用户头像 URL
        String avatarUrl = "/avatars/" + filename;
        User user = userMapper.selectById(userId);
        user.setAvatarUrl(avatarUrl);
        user.setUpdatedAt(java.time.LocalDateTime.now());
        userMapper.updateById(user);

        log.info("Avatar uploaded: userId={}, file={}", userId, filename);
        return avatarUrl;
    }
}
