package com.yuexia.controller;

import com.yuexia.dto.ApiResponse;
import com.yuexia.dto.UpdateProfileRequest;
import com.yuexia.dto.UserProfileVO;
import com.yuexia.entity.User;
import com.yuexia.service.MemoryService;
import com.yuexia.service.UserService;
import lombok.RequiredArgsConstructor;
import org.springframework.http.MediaType;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;

@RestController
@RequestMapping("/v1/users")
@RequiredArgsConstructor
public class UserController {

    private final UserService userService;
    private final MemoryService memoryService;

    // ===== T2-01: GET /v1/users/me — 完整个人资料 =====

    @GetMapping("/me")
    public ApiResponse<UserProfileVO> getCurrentUser(
            @AuthenticationPrincipal Long userId) {
        UserProfileVO profile = userService.getUserProfile(userId);
        return ApiResponse.ok(profile);
    }

    // ===== T2-02: PUT /v1/users/me — 更新个人资料 =====

    @PutMapping("/me")
    public ApiResponse<UserProfileVO> updateProfile(
            @AuthenticationPrincipal Long userId,
            @RequestBody UpdateProfileRequest request) {
        UserProfileVO profile = userService.updateProfile(userId, request);
        return ApiResponse.ok(profile);
    }

    // ===== T2-03: POST /v1/users/me/avatar — 上传头像 =====

    @PostMapping(value = "/me/avatar", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    public ApiResponse<?> uploadAvatar(
            @AuthenticationPrincipal Long userId,
            @RequestParam("file") MultipartFile file) {
        String avatarUrl = userService.uploadAvatar(userId, file);
        return ApiResponse.ok(java.util.Map.of("avatar", avatarUrl));
    }

    // ===== T2-04: GET /v1/users/me/export — 导出用户数据 =====

    @GetMapping("/me/export")
    public ApiResponse<String> exportData(
            @AuthenticationPrincipal Long userId) {
        String data = userService.exportConversations(userId);
        return ApiResponse.ok(data);
    }
}
