package com.yuexia.service;

import com.yuexia.dto.UpdateProfileRequest;
import com.yuexia.dto.UserProfileVO;
import com.yuexia.entity.User;
import org.springframework.web.multipart.MultipartFile;

public interface UserService {

    User getOrCreateByOpenid(String openid);

    User getById(Long id);

    void checkDailyLimit(User user);

    String exportConversations(Long userId);

    UserProfileVO getUserProfile(Long userId);

    UserProfileVO updateProfile(Long userId, UpdateProfileRequest request);

    String uploadAvatar(Long userId, MultipartFile file);
}
