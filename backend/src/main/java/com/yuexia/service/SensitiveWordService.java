package com.yuexia.service;

/**
 * 敏感词检测服务接口
 */
public interface SensitiveWordService {

    /**
     * 检测文本是否包含敏感词
     *
     * @param text 待检测文本
     * @return true=包含敏感词，false=不包含
     */
    boolean containsSensitiveWord(String text);
}
