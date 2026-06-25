package com.yuexia.controller;

import com.yuexia.dto.*;
import com.yuexia.service.RelationService;
import lombok.RequiredArgsConstructor;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;

/**
 * 关系控制器
 * Phase 6 任务：
 * T6-01: POST /v1/relations — 建立关系（加前置验证）
 * T6-02: GET /v1/relations — 我的关系列表
 * T6-03: GET /v1/relations/:characterId — 关系详情
 * T6-04: DELETE /v1/relations/:characterId — 删除关系
 */
@RestController
@RequestMapping("/v1/relations")
@RequiredArgsConstructor
public class RelationController {

    private final RelationService relationService;

    // ===== T6-01: 建立关系（加前置验证）=====

    @PostMapping
    public ApiResponse<RelationDetailVO> establishRelation(
            @AuthenticationPrincipal Long userId,
            @RequestBody EstablishRelationRequest request) {
        RelationDetailVO detail = relationService.establishRelation(userId, request);
        return ApiResponse.ok(detail);
    }

    // ===== T6-02: 我的关系列表 =====

    @GetMapping
    public ApiResponse<RelationListVO> getRelations(
            @AuthenticationPrincipal Long userId) {
        RelationListVO result = relationService.getRelationList(userId);
        return ApiResponse.ok(result);
    }

    // ===== T6-03: 关系详情 =====

    @GetMapping("/{characterId}")
    public ApiResponse<RelationDetailVO> getRelationDetail(
            @AuthenticationPrincipal Long userId,
            @PathVariable Long characterId) {
        RelationDetailVO detail = relationService.getRelationDetail(userId, characterId);
        return ApiResponse.ok(detail);
    }

    // ===== T6-04: 删除关系 =====

    @DeleteMapping("/{characterId}")
    public ApiResponse<Void> deleteRelation(
            @AuthenticationPrincipal Long userId,
            @PathVariable Long characterId) {
        relationService.deleteRelation(userId, characterId);
        return ApiResponse.ok();
    }
}
