package com.yuexia.dto;

import com.fasterxml.jackson.annotation.JsonInclude;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.util.List;

/**
 * 角色卡 DTO
 * <p>
 * 对应 characters 表的 cardJson JSON 列，
 * 承载角色卡完整数据（外貌、性格、背景、说话风格等维度）。
 * <p>
 * JSON 结构参考 SillyTavern 角色卡格式，包含以下字段：
 * - name, age, type: 基础身份信息
 * - appearance: 外貌描述
 * - personality: 性格描述
 * - background: 背景故事
 * - speaking: 说话风格
 * - habit: 习惯/小动作
 * - scent: 气味描述
 * - vibe: 气质/氛围
 * - quench: 核心吸引力
 * - nicknames: 称呼列表
 * - specialInteraction: 特殊互动描述
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
@JsonInclude(JsonInclude.Include.NON_NULL)
public class CharacterCardDTO {

    // ===== 基础身份 =====
    private String name;
    private Integer age;
    private String type;

    // ===== 角色维度 =====

    /** 外貌描述 */
    private String appearance;

    /** 性格描述 */
    private String personality;

    /** 背景故事 */
    private String background;

    /** 说话风格 */
    private String speaking;

    /** 习惯/小动作 */
    private String habit;

    /** 气味描述 */
    private String scent;

    /** 气质/氛围 */
    private String vibe;

    /** 核心吸引力 */
    private String quench;

    /** 称呼列表（如：小茉莉、焦糖、气泡水、小苦） */
    private List<String> nicknames;

    /** 特殊互动描述 */
    private String specialInteraction;
}
