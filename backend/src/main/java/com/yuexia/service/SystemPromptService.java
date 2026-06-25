package com.yuexia.service;

/**
 * 系统启动时检查角色 System Prompt，如果为空则自动填充
 */
public interface SystemPromptService {

    void initPromptsIfEmpty();

    /**
     * 渲染角色的 System Prompt，替换模板中的占位符
     *
     * @param characterId 角色ID
     * @param userId      用户ID
     * @return 渲染后的完整 System Prompt
     */
    String renderPrompt(Long characterId, Long userId);
}
