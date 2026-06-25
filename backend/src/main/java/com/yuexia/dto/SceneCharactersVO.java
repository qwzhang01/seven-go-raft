package com.yuexia.dto;

import com.fasterxml.jackson.annotation.JsonInclude;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.util.List;

/**
 * 场景角色列表 VO
 * 对齐 api-design.md 6.1 出参
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
@JsonInclude(JsonInclude.Include.NON_NULL)
public class SceneCharactersVO {

    private SceneVO scene;
    private List<CharacterListItemVO> characters;
}
