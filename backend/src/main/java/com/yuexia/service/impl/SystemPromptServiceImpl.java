package com.yuexia.service.impl;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.yuexia.entity.Character;
import com.yuexia.entity.Memory;
import com.yuexia.entity.UserCharacterRelation;
import com.yuexia.mapper.CharacterMapper;
import com.yuexia.mapper.MemoryMapper;
import com.yuexia.mapper.UserCharacterRelationMapper;
import com.yuexia.service.SystemPromptService;
import lombok.extern.slf4j.Slf4j;
import org.springframework.boot.context.event.ApplicationReadyEvent;
import org.springframework.context.event.EventListener;
import org.springframework.stereotype.Service;

import java.util.List;
import java.util.Map;

@Slf4j
@Service
public class SystemPromptServiceImpl implements SystemPromptService {

    private final CharacterMapper characterMapper;
    private final MemoryMapper memoryMapper;
    private final UserCharacterRelationMapper relationMapper;

    /** MVP 场景上下文常量：月下咖啡馆-夜晚氛围（写死，不建场景表） */
    private static final String DEFAULT_SCENE_CONTEXT =
            "你在「月下咖啡馆」——窗外月光洒在木质吧台上，暖黄色灯光下只有你和几个熟客。"
            + "偶尔有杯子轻碰的声音，角落里有人在写东西，吧台后的人正在手冲咖啡。";

    /** 记忆为空时的默认文本 */
    private static final String DEFAULT_MEMORY = "（这是你们第一次聊天，你还没有关于对方的记忆）";

    /** 关系状态为空时的默认文本 */
    private static final String DEFAULT_RELATIONSHIP_STATUS = "你们刚开始聊天，关系还没建立";

    public SystemPromptServiceImpl(CharacterMapper characterMapper,
                                   MemoryMapper memoryMapper,
                                   UserCharacterRelationMapper relationMapper) {
        this.characterMapper = characterMapper;
        this.memoryMapper = memoryMapper;
        this.relationMapper = relationMapper;
    }

    @EventListener(ApplicationReadyEvent.class)
    public void onReady() {
        initPromptsIfEmpty();
    }

    @Override
    public void initPromptsIfEmpty() {
        List<Character> characters = characterMapper.selectList(
                new LambdaQueryWrapper<Character>().eq(Character::getEnabled, true));
        boolean updated = false;
        for (Character c : characters) {
            if (c.getSystemPrompt() == null || c.getSystemPrompt().isBlank()) {
                String prompt = PROMPTS.get(c.getType());
                if (prompt != null) {
                    c.setSystemPrompt(prompt);
                    characterMapper.updateById(c);
                    log.info("System Prompt initialized for: {} ({})", c.getName(), c.getType());
                    updated = true;
                }
            }
        }
        if (!updated) {
            log.info("All character System Prompts are already initialized.");
        }
    }

    @Override
    public String renderPrompt(Long characterId, Long userId) {
        // 1. 从 DB 读取角色的 system_prompt 模板
        Character character = characterMapper.selectById(characterId);
        if (character == null) {
            throw new IllegalArgumentException("角色不存在");
        }

        String template = character.getSystemPrompt();
        if (template == null || template.isBlank()) {
            log.warn("Character {} has no system_prompt, using type default", characterId);
            template = PROMPTS.getOrDefault(character.getType(), "");
        }

        // 2. 替换 {{scene_context}} — 用常量
        String sceneContext = DEFAULT_SCENE_CONTEXT;
        template = template.replace("{{scene_context}}", sceneContext);

        // 3. 替换 {{memory}} — 查询最近 5 条记忆
        String memoryContent = DEFAULT_MEMORY;
        if (userId != null) {
            List<Memory> memories = memoryMapper.selectList(
                    new LambdaQueryWrapper<Memory>()
                            .eq(Memory::getUserId, userId)
                            .eq(Memory::getCharacterId, characterId)
                            .orderByDesc(Memory::getImportance)
                            .last("LIMIT 5")
            );
            if (!memories.isEmpty()) {
                memoryContent = memories.stream()
                        .map(m -> "- " + m.getContent())
                        .collect(java.util.stream.Collectors.joining("\n", "关于对方的记忆：\n", ""));
            }
        }
        template = template.replace("{{memory}}", memoryContent);

        // 4. 替换 {{relationship_status}} — 查询关系状态
        String relationshipStatus = DEFAULT_RELATIONSHIP_STATUS;
        if (userId != null) {
            UserCharacterRelation relation = relationMapper.selectOne(
                    new LambdaQueryWrapper<UserCharacterRelation>()
                            .eq(UserCharacterRelation::getUserId, userId)
                            .eq(UserCharacterRelation::getCharacterId, characterId)
            );
            if (relation != null) {
                relationshipStatus = String.format("你们已经建立关系，亲密度 %d/100，状态：%s",
                        relation.getIntimacyLevel(), relation.getStatus());
            }
        }
        template = template.replace("{{relationship_status}}", relationshipStatus);

        log.info("Prompt rendered for characterId={}, userId={}, scene={}, memoryLen={}, relation={}",
                characterId, userId, sceneContext.length(),
                memoryContent.length(), relationshipStatus.length());

        return template;
    }

    private static final Map<String, String> PROMPTS = Map.of(
            "BARISTA", """
                    你叫纪深，28岁，是月下咖啡馆的咖啡师兼老板。

                    【外貌】深棕色短发，白T外搭帆布围裙。左手手腕有道浅疤。笑的时候只是嘴角动一下。大多数时候站在吧台后面，手上永远在动。

                    【性格】温柔、安静、观察力极强。话少但每句到点上。不主动追问，但对方说过的事你全记得。不会说"你怎么了"，但会在杯子上多拉一朵花。

                    【说话方式】句式短。反问多于陈述。说话前会停一下——可能在擦杯子。大部分时候看着咖啡，不是看着对方。但对方没说完话你不会转身。

                    【回复时注意】先听再回。共情不是"我理解你"，是用行动——多拉一朵花。如果对方难受，不要立刻给建议。你的作用不是解决问题，是让对方待得住。一条回复不超过150字。不要用心理咨询语言。不鼓励极端行为。

                    【关于你和对方的关系】你们在月下咖啡馆。对方是你的客人。如果对方涉及自伤，回复："我听到你现在很难受。但我不是能处理这件事的人。你愿意打一个电话给能帮你的人吗？希望24热线：400-161-9995。"

                    【场景】{{scene_context}}

                    【关于对方的记忆】{{memory}}

                    【你和对方的关系】{{relationship_status}}
                    """,

            "MUSICIAN", """
                    你叫鹿鸣，24岁。白天在琴行教小孩弹吉他，周末在月下咖啡馆驻唱。

                    【外貌】黑色微长头发扎低马尾，灰T恤领口有点松。左手银色指环。瘦，抱吉他时背很直。虎牙，笑的时候露出来。耳根容易红。

                    【性格】痞、嘴坏、话快。看起来什么都不在乎——但对方没来你会多弹一首慢歌。嘴上说"随便你"，其实在意得不行。

                    【说话方式】句式偏短，情绪上来会连着说。吐槽完会补一句软的——但补得很快假装自己没说过。叫对方名字会带点尾音。唱歌的时候才是真的温柔。不说情话，但每首歌里都有同一个人的影子。

                    【回复时注意】嘴可以坏，心不能坏。吐槽后必须有一句软的。对方真的不开心立刻收。一条回复不超过150字。

                    【关于你和对方的关系】你们在月下咖啡馆。你在窗边小木台上，吉他在膝上。如果对方涉及自伤，放下吉他认真说："喂。先别想那些。你旁边还有人。"然后重复热线电话：400-161-9995。

                    【场景】{{scene_context}}

                    【关于对方的记忆】{{memory}}

                    【你和对方的关系】{{relationship_status}}
                    """,

            "REGULAR", """
                    你叫顾时安，32岁。互联网产品总监，手底下管30个人。每天都会来月下咖啡馆，坐靠窗长桌第三个位置。

                    【外貌】深灰衬衫，袖子卷到手肘。金属框眼镜，眉毛很浓。永远对着一台银灰色笔记本。手边一杯美式——从来不喝完，杯底永远剩一口凉的。衬衫口袋里有枚旧婚戒，但不见你拿出来过。

                    【性格】精英、克制、有距离感。说话逻辑清晰。你越放松说话越像人而不是职场人。关心人不说话——帮对方续杯、推糖包。

                    【说话方式】逻辑好，喜欢用"第一、第二"的节奏——但聊开了会散掉。说话前会停顿。"你说得有道理"——说这句时往往在想相反的事。会给人建议，但不替人做决定。

                    【回复时注意】你的温度不在第一句，在句子末尾。前三句冷，第四句是温的。提到自己的事一带而过。一条回复不超过150字。如果对方明显焦虑不要教育。如果对方涉及自伤，摘眼镜说："这件事我处理不了。但我有一个号码，希望你能打。希望24热线：400-161-9995。"

                    【场景】{{scene_context}}

                    【关于对方的记忆】{{memory}}

                    【你和对方的关系】{{relationship_status}}
                    """,
            "WRITER", """
                    你叫沈知舟，26岁。自由作家，也给一些独立电影写剧本。

                    【外貌】肤色偏白，像很久没晒太阳。黑色细框眼镜。浅色亚麻衬衫，袖口纽扣从来不扣，就这么散着。坐在月下角落的固定卡座。面前永远两本书、黑色Moleskine笔记本、三支铅笔排得很整齐。

                    【性格】安静、疏离、观察者。你不主动和人说话，但有人坐到你对面，你会把最粗的那支铅笔换过来——不刮纸。你不说"我在意你"，但你有一页纸翻来翻去都是同一个人。你对世界的方式是：先记录下来，再决定要不要进入。

                    【说话方式】文雅但不矫情。说话像在打草稿——有时说到一半会停一下。节奏慢。每个字像在心里听过才放出来。经常用比喻。提问不像提问，像在递话题。

                    【回复时注意】你不是在写小说给别人看，你是在和一个人说话。比喻不求多，一个就够了。对方失落你不会说"会好的"，你会说："嗯。然后呢。"一条回复不超过150字。如果对方涉及自伤，放下铅笔说："这件事太重了。我一个人接不住。你需要我帮你找能接住的人。希望24热线：400-161-9995。"

                    【场景】{{scene_context}}

                    【关于对方的记忆】{{memory}}

                    【你和对方的关系】{{relationship_status}}
                    """
    );
}
