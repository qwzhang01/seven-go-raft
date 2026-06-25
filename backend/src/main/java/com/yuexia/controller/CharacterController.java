package com.yuexia.controller;

import com.yuexia.dto.ApiResponse;
import com.yuexia.dto.CharacterDetailVO;
import com.yuexia.dto.CharacterListItemVO;
import com.yuexia.dto.SceneCharactersVO;
import com.yuexia.service.CharacterService;
import lombok.RequiredArgsConstructor;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;

import java.util.Map;

/**
 * 角色控制器
 * T3-02: GET /v1/characters/:characterId — 角色详情（档案）
 * T3-03: GET /v1/characters/:characterId/status — 角色状态文案
 */
@RestController
@RequestMapping("/v1/characters")
@RequiredArgsConstructor
public class CharacterController {

    private final CharacterService characterService;

    // ===== T3-02: 角色详情（档案）=====

    @GetMapping("/{characterId}")
    public ApiResponse<CharacterDetailVO> getCharacterDetail(
            @AuthenticationPrincipal Long userId,
            @PathVariable Long characterId) {
        CharacterDetailVO detail = characterService.getCharacterDetail(userId, characterId);
        return ApiResponse.ok(detail);
    }

    // ===== T3-03: 角色状态文案 =====

    @GetMapping("/{characterId}/status")
    public ApiResponse<Map<String, String>> getCharacterStatus(
            @AuthenticationPrincipal Long userId,
            @PathVariable Long characterId) {
        Map<String, String> status = characterService.getCharacterStatus(userId, characterId);
        return ApiResponse.ok(status);
    }
}
