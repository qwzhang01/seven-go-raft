package com.yuexia.dto;

import com.fasterxml.jackson.annotation.JsonInclude;
import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

/**
 * 更新个人资料请求 DTO
 * 对齐 api-design.md 5.2 入参
 */
@Data
@NoArgsConstructor
@AllArgsConstructor
@JsonInclude(JsonInclude.Include.NON_NULL)
public class UpdateProfileRequest {

    /** 昵称 */
    private String nickname;

    /** 性别 */
    private String gender;

    /** 生日 */
    private String birthday;

    /** 个人简介 */
    private String bio;
}
