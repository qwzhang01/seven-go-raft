package com.yuexia.service;

import com.yuexia.dto.*;

public interface MemoryService {

    /**
     * 构建注入 LLM 的记忆上下文
     */
    String buildMemoryContext(Long userId, Long characterId);

    /**
     * T7-01: 获取角色对用户的记忆列表
     */
    MemoryListVO getMemoryList(Long userId, Long characterId);

    /**
     * T7-02: 更新记忆条目
     */
    MemoryItemVO updateMemory(Long userId, Long characterId, Long memoryId, UpdateMemoryRequest request);

    /**
     * T7-03: 删除记忆条目
     */
    void deleteMemory(Long userId, Long characterId, Long memoryId);
}
