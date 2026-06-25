package com.yuexia.controller;

import com.yuexia.dto.ApiResponse;
import com.yuexia.dto.SceneCharactersVO;
import com.yuexia.service.SceneService;
import lombok.RequiredArgsConstructor;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;

/**
 * 场景控制器
 * T3-01: GET /v1/scenes/:sceneId/characters — 场景角色列表
 */
@RestController
@RequestMapping("/v1/scenes")
@RequiredArgsConstructor
public class SceneController {

    private final SceneService sceneService;

    @GetMapping("/{sceneId}/characters")
    public ApiResponse<SceneCharactersVO> getSceneCharacters(
            @AuthenticationPrincipal Long userId,
            @PathVariable Long sceneId) {
        SceneCharactersVO vo = sceneService.getSceneCharacters(userId, sceneId);
        return ApiResponse.ok(vo);
    }
}
