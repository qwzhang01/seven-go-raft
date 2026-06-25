package com.yuexia.util;

import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.extern.slf4j.Slf4j;

import java.util.ArrayList;
import java.util.List;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

/**
 * AI 回复多段拆分工具
 * 将 AI 回复拆分为动作描述（isAction=true）和对话内容（isAction=false）
 *
 * 拆分规则：
 * - 「」或『』内的内容为对话内容（isAction=false）
 * - 「」或『』外的内容为动作描述（isAction=true）
 * - 如果整条消息没有「」标记，则全部作为对话内容
 * - 如果整条消息全在「」内，则只有一条对话消息
 */
@Slf4j
public class MessageParser {

    /** 匹配「」或『』内的内容 */
    private static final Pattern DIALOGUE_PATTERN = Pattern.compile("[「『]([^」』]+)[」』]");

    /**
     * 解析 AI 回复，拆分为多条消息段
     *
     * @param rawContent AI 原始回复
     * @return 拆分后的消息段列表（按出现顺序）
     */
    public static List<ParsedSegment> parse(String rawContent) {
        List<ParsedSegment> segments = new ArrayList<>();
        if (rawContent == null || rawContent.isBlank()) {
            return segments;
        }

        String content = rawContent.trim();

        // 如果没有对话标记，全部作为对话内容
        Matcher matcher = DIALOGUE_PATTERN.matcher(content);
        if (!matcher.find()) {
            segments.add(new ParsedSegment(content, false));
            return segments;
        }

        // 重新从头匹配
        matcher = DIALOGUE_PATTERN.matcher(content);
        int lastEnd = 0;
        boolean hasActionBefore = false;

        while (matcher.find()) {
            // 「」之前的部分为动作描述
            String before = content.substring(lastEnd, matcher.start()).trim();
            if (!before.isEmpty()) {
                // 去掉多余的分隔符
                before = before.replaceAll("^[，,。\\.\\s]+", "").replaceAll("[，,。\\.\\s]+$", "");
                if (!before.isEmpty()) {
                    segments.add(new ParsedSegment(before, true));
                    hasActionBefore = true;
                }
            }

            // 「」内的部分为对话内容
            String dialogue = matcher.group(1).trim();
            if (!dialogue.isEmpty()) {
                segments.add(new ParsedSegment(dialogue, false));
            }

            lastEnd = matcher.end();
        }

        // 最后一段动作描述
        String after = content.substring(lastEnd).trim();
        if (!after.isEmpty()) {
            after = after.replaceAll("^[，,。\\.\\s]+", "").replaceAll("[，,。\\.\\s]+$", "");
            if (!after.isEmpty()) {
                segments.add(new ParsedSegment(after, true));
            }
        }

        // 如果解析后为空（极端情况），返回原始内容作为对话
        if (segments.isEmpty()) {
            segments.add(new ParsedSegment(content, false));
        }

        return segments;
    }

    /**
     * 解析后的消息段
     */
    @Data
    @AllArgsConstructor
    public static class ParsedSegment {
        /** 段内容 */
        private String content;
        /** 是否为动作描述 */
        private boolean isAction;
    }
}
