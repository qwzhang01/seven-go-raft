package com.yuexia.service;

import com.yuexia.dto.*;

public interface RelationService {

    /**
     * T6-01: 建立关系（加前置验证）
     */
    RelationDetailVO establishRelation(Long userId, EstablishRelationRequest request);

    /**
     * T6-02: 我的关系列表
     */
    RelationListVO getRelationList(Long userId);

    /**
     * T6-03: 关系详情
     */
    RelationDetailVO getRelationDetail(Long userId, Long characterId);

    /**
     * T6-04: 删除关系
     */
    void deleteRelation(Long userId, Long characterId);
}
