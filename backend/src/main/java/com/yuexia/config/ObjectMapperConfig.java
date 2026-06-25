package com.yuexia.config;

import com.fasterxml.jackson.annotation.JsonInclude;
import com.fasterxml.jackson.core.JsonGenerator;
import com.fasterxml.jackson.databind.DeserializationFeature;
import com.fasterxml.jackson.databind.JsonSerializer;
import com.fasterxml.jackson.databind.MapperFeature;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.fasterxml.jackson.databind.SerializationFeature;
import com.fasterxml.jackson.databind.SerializerProvider;
import com.fasterxml.jackson.databind.json.JsonMapper;
import com.fasterxml.jackson.databind.module.SimpleModule;
import com.fasterxml.jackson.datatype.jsr310.JavaTimeModule;
import com.fasterxml.jackson.datatype.jsr310.deser.LocalDateDeserializer;
import com.fasterxml.jackson.datatype.jsr310.deser.LocalDateTimeDeserializer;
import com.fasterxml.jackson.datatype.jsr310.deser.LocalTimeDeserializer;
import com.fasterxml.jackson.datatype.jsr310.ser.LocalDateSerializer;
import com.fasterxml.jackson.datatype.jsr310.ser.LocalDateTimeSerializer;
import com.fasterxml.jackson.datatype.jsr310.ser.LocalTimeSerializer;
import com.yuexia.util.DateTimeUtil;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.context.annotation.Primary;

import java.io.IOException;
import java.text.DecimalFormat;
import java.text.SimpleDateFormat;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.LocalTime;

/**
 * Jackson ObjectMapper 全局配置。
 * <p>
 * 统一 JSON 序列化/反序列化行为：
 * <ul>
 *   <li>Java 8 时间类型使用标准格式（与 {@link DateTimeUtil} 保持一致）</li>
 *   <li>Double 保留 2 位小数，防止科学计数法</li>
 *   <li>不区分大小写属性映射</li>
 *   <li>忽略未知 JSON 字段</li>
 *   <li>包含 null 字段（按需可改为 NON_NULL）</li>
 * </ul>
 *
 * @author avinzhang
 */
@Configuration
public class ObjectMapperConfig {

    @Primary
    @Bean
    public ObjectMapper objectMapper() {
        ObjectMapper objectMapper = JsonMapper.builder()
                // 不区分大小写
                .enable(MapperFeature.ACCEPT_CASE_INSENSITIVE_PROPERTIES)
                // 忽略空 Bean 转 JSON 的异常
                .disable(SerializationFeature.FAIL_ON_EMPTY_BEANS)
                // 日期不序列化为时间戳
                .disable(SerializationFeature.WRITE_DATES_AS_TIMESTAMPS)
                // 忽略 JSON 中存在但 Java 对象不存在的属性
                .disable(DeserializationFeature.FAIL_ON_UNKNOWN_PROPERTIES)
                // 反序列化时不自动调整时区
                .disable(DeserializationFeature.ADJUST_DATES_TO_CONTEXT_TIME_ZONE)
                .build();

        // 全部字段列入（含 null）
        objectMapper.setSerializationInclusion(JsonInclude.Include.ALWAYS);
        objectMapper.setDateFormat(new SimpleDateFormat(DateTimeUtil.NORM_DATETIME_PATTERN));

        // Java 8 时间模块
        JavaTimeModule javaTimeModule = new JavaTimeModule();
        javaTimeModule.addSerializer(LocalDateTime.class,
                new LocalDateTimeSerializer(DateTimeUtil.NORM_DATETIME_FORMATTER));
        javaTimeModule.addDeserializer(LocalDateTime.class,
                new LocalDateTimeDeserializer(DateTimeUtil.NORM_DATETIME_FORMATTER));
        javaTimeModule.addSerializer(LocalDate.class,
                new LocalDateSerializer(DateTimeUtil.NORM_DATE_FORMATTER));
        javaTimeModule.addDeserializer(LocalDate.class,
                new LocalDateDeserializer(DateTimeUtil.NORM_DATE_FORMATTER));
        javaTimeModule.addSerializer(LocalTime.class,
                new LocalTimeSerializer(DateTimeUtil.NORM_TIME_FORMATTER));
        javaTimeModule.addDeserializer(LocalTime.class,
                new LocalTimeDeserializer(DateTimeUtil.NORM_TIME_FORMATTER));
        objectMapper.registerModule(javaTimeModule);

        // Double 格式化：保留 2 位小数，防止科学计数法
        SimpleModule doubleModule = new SimpleModule();
        doubleModule.addSerializer(Double.class, new DoubleFormatSerializer());
        objectMapper.registerModule(doubleModule);

        return objectMapper;
    }

    // ==================== Double 格式化序列化器 ====================

    private static class DoubleFormatSerializer extends JsonSerializer<Double> {
        private static final DecimalFormat FORMAT = new DecimalFormat("###.##");

        @Override
        public void serialize(Double value, JsonGenerator gen, SerializerProvider provider)
                throws IOException {
            if (value != null) {
                try {
                    gen.writeNumber(FORMAT.parse(FORMAT.format(value)).doubleValue());
                } catch (Exception e) {
                    gen.writeNumber(value);
                }
            }
        }
    }
}