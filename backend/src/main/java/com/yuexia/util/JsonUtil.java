package com.yuexia.util;

import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.databind.ObjectMapper;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Component;

import jakarta.annotation.PostConstruct;

/**
 * JSON 工具类
 * <p>
 * 基于 Jackson 的序列化/反序列化封装。
 * 使用 Spring 全局配置的 ObjectMapper（见 {@link com.yuexia.config.ObjectMapperConfig}），
 * 确保 Java 8 时间格式、Double 精度、大小写不敏感等配置全局统一。
 */
@Slf4j
@Component
public class JsonUtil {

    @Autowired
    private ObjectMapper objectMapper;

    private static JsonUtil instance;

    @PostConstruct
    public void init() {
        instance = this;
    }

    /**
     * 对象 → JSON 字符串
     *
     * @param obj 待序列化对象
     * @return JSON 字符串，序列化失败返回 null
     */
    public static String obj2String(Object obj) {
        if (obj == null) {
            return null;
        }
        try {
            return instance.objectMapper.writeValueAsString(obj);
        } catch (JsonProcessingException e) {
            log.error("JSON serialization failed", e);
            return null;
        }
    }

    /**
     * 对象 → 格式化 JSON 字符串（缩进2空格）
     *
     * @param obj 待序列化对象
     * @return 格式化 JSON 字符串，序列化失败返回 null
     */
    public static String obj2PrettyString(Object obj) {
        if (obj == null) {
            return null;
        }
        try {
            return instance.objectMapper.writerWithDefaultPrettyPrinter().writeValueAsString(obj);
        } catch (JsonProcessingException e) {
            log.error("JSON pretty serialization failed", e);
            return null;
        }
    }

    /**
     * JSON 字符串 → 对象
     *
     * @param json  JSON 字符串
     * @param clazz 目标类型
     * @param <T>   泛型
     * @return 反序列化对象，失败返回 null
     */
    public static <T> T string2Obj(String json, Class<T> clazz) {
        if (json == null || json.isBlank()) {
            return null;
        }
        try {
            return instance.objectMapper.readValue(json, clazz);
        } catch (JsonProcessingException e) {
            log.error("JSON deserialization failed", e);
            return null;
        }
    }

    /**
     * 获取全局 ObjectMapper（只读）
     */
    public static ObjectMapper getObjectMapper() {
        return instance.objectMapper;
    }
}
