package com.yuexia.controller;

import com.yuexia.dto.*;
import com.yuexia.service.MemoryService;
import lombok.RequiredArgsConstructor;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;

/**
 * 记忆控制器
 * Phase 7 任务：
 * T7-01: GET /v1/memories/:characterId — 角色对用户的记忆
 * T7-02: PUT /v1/memories/:characterId/:memoryId — 更新记忆条目
 * T7-03: DELETE /v1/memories/:characterId/:memoryId — 删除记忆条目
 */
@RestController
@RequestMapping("/v1/memories")
@RequiredArgsConstructor
public class MemoryController {

    private final MemoryService memoryService;

    // ===== T7-01: 角色对用户的记忆 =====

    @GetMapping("/{characterId}")
    public ApiResponse<MemoryListVO> getMemories(
            @AuthenticationPrincipal Long userId,
            @PathVariable Long characterId) {
        MemoryListVO result = memoryService.getMemoryList(userId, characterId);
        return ApiResponse.ok(result);
    }

    // ===== T7-02: 更新记忆条目 =====

    @PutMapping("/{characterId}/{memoryId}")
    public ApiResponse<MemoryItemVO> updateMemory(
            @AuthenticationPrincipal Long userId,
            @PathVariable Long characterId,
            @PathVariable Long memoryId,
            @RequestBody UpdateMemoryRequest request) {
        MemoryItemVO result = memoryService.updateMemory(userId, characterId, memoryId, request);
        return ApiResponse.ok(result);
    }

    // ===== T7-03: 删除记忆条目 =====

    @DeleteMapping("/{characterId}/{memoryId}")
    public ApiResponse<Void> deleteMemory(
            @AuthenticationPrincipal Long userId,
            @PathVariable Long characterId,
            @PathVariable Long memoryId) {
        memoryService.deleteMemory(userId, characterId, memoryId);
        return ApiResponse.ok();
    }
}
