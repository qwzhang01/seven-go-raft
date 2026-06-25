package com.yuexia.util;

import java.time.Duration;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;

/**
 * 日期时间工具类
 * <p>
 * 提供常用日期格式化、计算等功能。
 */
public class DateTimeUtil {

    /** 精确到毫秒的日期时间格式（如：2026-06-20 05:46:12.123） */
    public static final DateTimeFormatter NORM_DATETIME_MS_FORMATTER =
            DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss.SSS");

    /** 精确到秒的日期时间格式（如：2026-06-20 05:46:12） */
    public static final DateTimeFormatter NORM_DATETIME_FORMATTER =
            DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss");

    /** 日期格式（如：2026-06-20） */
    public static final DateTimeFormatter NORM_DATE_FORMATTER =
            DateTimeFormatter.ofPattern("yyyy-MM-dd");

    /** 时间格式（如：05:46:12） */
    public static final DateTimeFormatter NORM_TIME_FORMATTER =
            DateTimeFormatter.ofPattern("HH:mm:ss");

    /** 精确到秒的日期时间字符串格式（供 SimpleDateFormat 使用） */
    public static final String NORM_DATETIME_PATTERN = "yyyy-MM-dd HH:mm:ss";

    /**
     * 格式化日期时间（精确到毫秒）
     */
    public static String formatDateTimeMs(LocalDateTime dateTime) {
        return dateTime.format(NORM_DATETIME_MS_FORMATTER);
    }

    /**
     * 格式化日期时间（精确到秒）
     */
    public static String formatDateTime(LocalDateTime dateTime) {
        return dateTime.format(NORM_DATETIME_FORMATTER);
    }

    /**
     * 格式化日期
     */
    public static String formatDate(LocalDateTime dateTime) {
        return dateTime.format(NORM_DATE_FORMATTER);
    }

    /**
     * 计算两个时间点之间的毫秒差
     */
    public static long durationMillis(LocalDateTime start, LocalDateTime end) {
        return Duration.between(start, end).toMillis();
    }
}
