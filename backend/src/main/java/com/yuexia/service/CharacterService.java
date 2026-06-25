package com.yuexia.service;

import com.yuexia.dto.CharacterDetailVO;
import com.yuexia.entity.Character;

import java.util.List;
import java.util.Map;

public interface CharacterService {

    List<Character> listAll();

    Character getById(Long id);

    CharacterDetailVO getCharacterDetail(Long userId, Long characterId);

    Map<String, String> getCharacterStatus(Long userId, Long characterId);
}
