package com.yuexia.dto;

import com.fasterxml.jackson.annotation.JsonInclude;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.util.List;

/**
 * 角色详情（档案）VO
 * 对齐 api-design.md 6.2 出参
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
@JsonInclude(JsonInclude.Include.NON_NULL)
public class CharacterDetailVO {

    // ===== 基础信息 =====
    private Long id;
    private String name;
    private String type;
    private Integer age;
    private String occupation;
    private String oneLiner;
    private String avatarColor;
    private String location;

    // ===== 背景故事 =====
    @JsonInclude(JsonInclude.Include.ALWAYS)
    private String backstory;

    // ===== 角色卡 =====
    private CharacterCardDTO cardJson;

    // ===== 关系信息（仅已建立关系时返回）=====
    private String relationStatus;
    private String customNickname;

    // ===== 记忆列表（始终返回，无关系时为空列表）=====
    private List<MemoryItemVO> memories;

    @Data
    @Builder
    @NoArgsConstructor
    @AllArgsConstructor
    @JsonInclude(JsonInclude.Include.NON_NULL)
    public static class MemoryItemVO {
        private Long id;
        private String content;
        private String category;
        private Integer importance;
        private String createdAt;
    }
}
