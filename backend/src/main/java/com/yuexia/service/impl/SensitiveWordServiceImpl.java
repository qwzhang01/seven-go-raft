package com.yuexia.service.impl;

import com.yuexia.service.SensitiveWordService;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;

import java.util.Arrays;
import java.util.HashSet;
import java.util.Set;
import java.util.regex.Pattern;

/**
 * 敏感词检测服务实现
 * MVP 阶段使用内置敏感词列表，后续可替换为外部词库或第三方 API
 */
@Slf4j
@Service
public class SensitiveWordServiceImpl implements SensitiveWordService {

    @Value("${app.security.content-moderation.enabled:true}")
    private boolean moderationEnabled;

    /**
     * 内置敏感词列表（MVP 阶段）
     * 后续可从文件或数据库加载完整词库
     */
    private static final Set<String> SENSITIVE_WORDS = new HashSet<>(Arrays.asList(
            // 政治敏感
            "法轮功", "六四", "天安门事件",
            // 色情
            "色情", "裸体", "性交", "做爱", "黄色网站",
            // 暴力
            "杀人", "炸弹", "恐怖袭击", "自杀方法",
            // 辱骂
            "傻逼", "操你", "滚蛋", "去死",
            // 其他
            "赌博", "毒品", "海洛因", "冰毒"
    ));

    /** 敏感词正则模式（编译一次提高性能） */
    private static final Pattern SENSITIVE_PATTERN = buildPattern();

    private static Pattern buildPattern() {
        String joined = String.join("|", SENSITIVE_WORDS);
        return Pattern.compile("(?i)(" + joined + ")");
    }

    @Override
    public boolean containsSensitiveWord(String text) {
        if (!moderationEnabled) {
            return false;
        }
        if (text == null || text.isBlank()) {
            return false;
        }

        boolean matched = SENSITIVE_PATTERN.matcher(text).find();
        if (matched) {
            log.warn("Sensitive word detected in text (length={})", text.length());
        }
        return matched;
    }
}
