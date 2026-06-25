package com.yuexia.service;

import com.yuexia.dto.SceneCharactersVO;

public interface SceneService {

    SceneCharactersVO getSceneCharacters(Long userId, Long sceneId);
}
