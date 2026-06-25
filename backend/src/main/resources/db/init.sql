-- ============================================================
-- 月下 · 数据库初始化脚本
-- MySQL 8
-- ============================================================

-- 用户表
CREATE TABLE IF NOT EXISTS users (
    id                      BIGINT       NOT NULL AUTO_INCREMENT PRIMARY KEY COMMENT '用户ID',
    openid                  VARCHAR(64)  NOT NULL UNIQUE                    COMMENT '微信openid',
    unionid                 VARCHAR(64)  NOT NULL DEFAULT ''                COMMENT '微信unionid',
    nickname                VARCHAR(64)  NOT NULL DEFAULT ''                COMMENT '昵称',
    avatarUrl               VARCHAR(512) NOT NULL DEFAULT ''                COMMENT '头像URL',
    subscriptionType        VARCHAR(32)  NOT NULL DEFAULT 'FREE'            COMMENT '订阅类型：FREE / MONTHLY / QUARTERLY',
    subscriptionExpiresAt   TIMESTAMP    NULL     DEFAULT NULL              COMMENT '订阅过期时间',
    todayMessageCount       INTEGER      NOT NULL DEFAULT 0                 COMMENT '今日已发消息数，每天零点重置',
    phone                   VARCHAR(20)  NOT NULL DEFAULT ''                COMMENT '手机号（可选绑定）',
    gender                  VARCHAR(16)  NOT NULL DEFAULT 'unset'           COMMENT '性别：unset / male / female / other',
    birthday                DATE         NULL     DEFAULT NULL              COMMENT '生日',
    bio                     VARCHAR(200) NOT NULL DEFAULT ''                COMMENT '个人简介（最长200字）',
    hasPassword             TINYINT(1)   NOT NULL DEFAULT 0                 COMMENT '是否已设置密码',
    wechatBound             TINYINT(1)   NOT NULL DEFAULT 0                 COMMENT '是否已绑定微信',
    createdBy               VARCHAR(64)  NOT NULL DEFAULT ''                COMMENT '创建人ID',
    updatedBy               VARCHAR(64)  NOT NULL DEFAULT ''                COMMENT '更新人ID',
    isDeleted               TINYINT(1)   NOT NULL DEFAULT 0                 COMMENT '软删除标记',
    createdAt               TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    updatedAt               TIMESTAMP    NULL     DEFAULT NULL              COMMENT '更新时间'
) COMMENT '用户表';

-- 角色表
CREATE TABLE IF NOT EXISTS characters (
    id                      BIGINT       NOT NULL AUTO_INCREMENT PRIMARY KEY COMMENT '角色ID',
    name                    VARCHAR(64)  NOT NULL DEFAULT ''                COMMENT '角色名称',
    type                    VARCHAR(32)  NOT NULL DEFAULT 'REGULAR'         COMMENT '角色类型：BARISTA / MUSICIAN / REGULAR / WRITER',
    role                    VARCHAR(64)  NOT NULL DEFAULT ''                COMMENT '角色身份描述',
    tagline                 VARCHAR(256) NOT NULL DEFAULT ''                COMMENT '角色口头禅/标语',
    oneLiner                VARCHAR(256) NOT NULL DEFAULT ''                COMMENT '角色一句话描述',
    avatarColor             VARCHAR(16)  NOT NULL DEFAULT '#8B4513'         COMMENT '角色头像颜色（如：#8B4513）',
    age                     INTEGER      NOT NULL DEFAULT 0                 COMMENT '角色年龄（显示用）',
    occupation              VARCHAR(64)  NOT NULL DEFAULT ''                COMMENT '角色职业（如：咖啡师/作家/音乐人）',
    firstMessage            TEXT         NOT NULL                           COMMENT '角色首条消息文案',
    location                VARCHAR(64)  NOT NULL DEFAULT ''                COMMENT '角色在场景中的位置',
    defaultStatus           VARCHAR(256) NOT NULL DEFAULT ''                COMMENT '角色默认状态描述',
    cardJson                JSON         NULL     DEFAULT NULL               COMMENT '角色卡完整JSON（默认空对象，由应用层初始化为{}）',
    systemPrompt            TEXT         NULL     DEFAULT NULL               COMMENT 'System Prompt完整文本',
    sortOrder               INTEGER      NOT NULL DEFAULT 0                 COMMENT '排序权重',
    sceneId                 BIGINT       NULL     DEFAULT NULL               COMMENT '角色所属场景ID',
    relationAvailability    VARCHAR(16)  NOT NULL DEFAULT 'available'       COMMENT '关系可用性：available / unavailable',
    enabled                 TINYINT(1)   NOT NULL DEFAULT 1                 COMMENT '是否启用',
    createdBy               VARCHAR(64)  NOT NULL DEFAULT ''                COMMENT '创建人ID',
    updatedBy               VARCHAR(64)  NOT NULL DEFAULT ''                COMMENT '更新人ID',
    isDeleted               TINYINT(1)   NOT NULL DEFAULT 0                 COMMENT '软删除标记',
    createdAt               TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    updatedAt               TIMESTAMP    NULL     DEFAULT NULL               COMMENT '更新时间',

    INDEX idx_characters_scene (sceneId)
) COMMENT '角色表';

-- 场景表
CREATE TABLE IF NOT EXISTS scenes (
    id                      BIGINT       NOT NULL AUTO_INCREMENT PRIMARY KEY COMMENT '场景ID',
    name                    VARCHAR(64)  NOT NULL DEFAULT ''                COMMENT '场景名称',
    atmosphere              TEXT         NULL     DEFAULT NULL               COMMENT '场景氛围描述',
    enabled                 TINYINT(1)   NOT NULL DEFAULT 1                 COMMENT '是否启用',
    createdBy               VARCHAR(64)  NOT NULL DEFAULT ''                COMMENT '创建人ID',
    updatedBy               VARCHAR(64)  NOT NULL DEFAULT ''                COMMENT '更新人ID',
    isDeleted               TINYINT(1)   NOT NULL DEFAULT 0                 COMMENT '软删除标记',
    createdAt               TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    updatedAt               TIMESTAMP    NULL     DEFAULT NULL               COMMENT '更新时间'
) COMMENT '场景表';

-- 角色状态文案池
CREATE TABLE IF NOT EXISTS character_status_texts (
    id                      BIGINT       NOT NULL AUTO_INCREMENT PRIMARY KEY COMMENT '记录ID',
    characterId             BIGINT       NOT NULL DEFAULT 0                 COMMENT '角色ID',
    relationStatus          VARCHAR(32)  NOT NULL DEFAULT 'browsing'        COMMENT '关系状态：browsing / chatting / established',
    timePeriod              VARCHAR(16)  NOT NULL DEFAULT 'afternoon'       COMMENT '时段：morning / afternoon / evening / night',
    statusText              VARCHAR(256) NOT NULL DEFAULT ''                COMMENT '状态文案',
    atmosphereText          TEXT         NULL     DEFAULT NULL               COMMENT '氛围文案',
    sortOrder               INTEGER      NOT NULL DEFAULT 0                 COMMENT '排序权重',
    createdBy               VARCHAR(64)  NOT NULL DEFAULT ''                COMMENT '创建人ID',
    updatedBy               VARCHAR(64)  NOT NULL DEFAULT ''                COMMENT '更新人ID',
    isDeleted               TINYINT(1)   NOT NULL DEFAULT 0                 COMMENT '软删除标记',
    createdAt               TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    updatedAt               TIMESTAMP    NULL     DEFAULT NULL               COMMENT '更新时间',

    INDEX idx_character_status_texts_char (characterId)
) COMMENT '角色状态文案池';

-- 聊天会话
CREATE TABLE IF NOT EXISTS chat_sessions (
    id                      BIGINT       NOT NULL AUTO_INCREMENT PRIMARY KEY COMMENT '会话ID',
    userId                  BIGINT       NOT NULL DEFAULT 0                 COMMENT '用户ID',
    characterId             BIGINT       NOT NULL DEFAULT 0                 COMMENT '角色ID',
    summary                 TEXT         NULL     DEFAULT NULL               COMMENT '对话摘要（第2层记忆）',
    sceneId                 BIGINT       NOT NULL DEFAULT 1                 COMMENT '场景ID（默认1=三又咖啡馆）',
    sceneName               VARCHAR(64)  NOT NULL DEFAULT ''                COMMENT '场景名称',
    atmosphere              TEXT         NULL     DEFAULT NULL               COMMENT '场景氛围描述',
    relationStatus          VARCHAR(32)  NOT NULL DEFAULT 'browsing'        COMMENT '关系状态：browsing / chatting / established',
    customNickname          VARCHAR(64)  NOT NULL DEFAULT ''                COMMENT '角色对用户的专属称呼',
    isFirstChat             TINYINT(1)   NOT NULL DEFAULT 1                 COMMENT '是否首次聊天',
    canEstablishRelation    TINYINT(1)   NOT NULL DEFAULT 0                 COMMENT '是否满足建立关系条件（≥5轮且未建立关系）',
    messageCount            INTEGER      NOT NULL DEFAULT 0                 COMMENT '会话消息总数',
    isDeleted               TINYINT(1)   NOT NULL DEFAULT 0                 COMMENT '软删除标记',
    unreadCount             INTEGER      NOT NULL DEFAULT 0                 COMMENT '未读消息计数',
    lastMessageAt           TIMESTAMP    NULL     DEFAULT NULL               COMMENT '最后消息时间',
    createdBy               VARCHAR(64)  NOT NULL DEFAULT ''                COMMENT '创建人ID',
    updatedBy               VARCHAR(64)  NOT NULL DEFAULT ''                COMMENT '更新人ID',
    createdAt               TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    updatedAt               TIMESTAMP    NULL     DEFAULT NULL               COMMENT '更新时间',

    INDEX idx_sessions_user_char (userId, characterId),
    INDEX idx_sessions_not_deleted (userId, isDeleted),
    INDEX idx_sessions_unread (userId, unreadCount)
) COMMENT '聊天会话表';

-- 聊天消息
CREATE TABLE IF NOT EXISTS chat_messages (
    id                      BIGINT       NOT NULL AUTO_INCREMENT PRIMARY KEY COMMENT '消息ID',
    sessionId               BIGINT       NOT NULL DEFAULT 0                 COMMENT '会话ID',
    role                    VARCHAR(16)  NOT NULL DEFAULT 'USER'            COMMENT '消息角色：USER / ASSISTANT',
    content                 TEXT         NOT NULL                           COMMENT '消息内容',
    tokensUsed              INTEGER      NOT NULL DEFAULT 0                 COMMENT '消耗Token数',
    isAction                TINYINT(1)   NOT NULL DEFAULT 0                 COMMENT '是否为动作描述（「」外的叙述）',
    isRegenerated           TINYINT(1)   NOT NULL DEFAULT 0                 COMMENT '是否为重新生成消息',
    status                  VARCHAR(16)  NOT NULL DEFAULT 'sent'            COMMENT '消息状态：sent / pending / failed',
    originalMessageId       BIGINT       NULL     DEFAULT NULL               COMMENT '重新生成前的原消息ID',
    reportReason            VARCHAR(256) NOT NULL DEFAULT ''                COMMENT '举报原因',
    isDeleted               TINYINT(1)   NOT NULL DEFAULT 0                 COMMENT '软删除标记',
    createdBy               VARCHAR(64)  NOT NULL DEFAULT ''                COMMENT '创建人ID',
    updatedBy               VARCHAR(64)  NOT NULL DEFAULT ''                COMMENT '更新人ID',
    createdAt               TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    updatedAt               TIMESTAMP    NULL     DEFAULT NULL               COMMENT '更新时间',
    INDEX idx_messages_session (sessionId),
    INDEX idx_messages_created (createdAt)
) COMMENT '聊天消息表';

-- 消息举报表
CREATE TABLE IF NOT EXISTS message_reports (
    id                      BIGINT       NOT NULL AUTO_INCREMENT PRIMARY KEY COMMENT '举报ID',
    userId                  BIGINT       NOT NULL DEFAULT 0                 COMMENT '举报人ID',
    messageId               BIGINT       NOT NULL DEFAULT 0                 COMMENT '被举报的消息ID',
    sessionId               BIGINT       NOT NULL DEFAULT 0                 COMMENT '会话ID',
    reason                  VARCHAR(32)  NOT NULL DEFAULT 'other'           COMMENT '举报原因：inappropriate / harmful / spam / other',
    detail                  TEXT         NULL     DEFAULT NULL               COMMENT '举报详情（可选）',
    status                  VARCHAR(16)  NOT NULL DEFAULT 'pending'         COMMENT '处理状态：pending / reviewed / resolved / dismissed',
    createdBy               VARCHAR(64)  NOT NULL DEFAULT ''                COMMENT '创建人ID',
    updatedBy               VARCHAR(64)  NOT NULL DEFAULT ''                COMMENT '更新人ID',
    isDeleted               TINYINT(1)   NOT NULL DEFAULT 0                 COMMENT '软删除标记',
    createdAt               TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    updatedAt               TIMESTAMP    NULL     DEFAULT NULL               COMMENT '更新时间',
    INDEX idx_message_reports_user (userId),
    INDEX idx_message_reports_status (status)
) COMMENT '消息举报表';

-- 用户-角色关系
CREATE TABLE IF NOT EXISTS user_character_relations (
    id                      BIGINT       NOT NULL AUTO_INCREMENT PRIMARY KEY COMMENT '关系ID',
    userId                  BIGINT       NOT NULL DEFAULT 0                 COMMENT '用户ID',
    characterId             BIGINT       NOT NULL DEFAULT 0                 COMMENT '角色ID',
    status                  VARCHAR(32)  NOT NULL DEFAULT 'BROWSING'        COMMENT '关系状态：BROWSING / CHATTING / ESTABLISHED',
    nickname                VARCHAR(64)  NOT NULL DEFAULT ''                COMMENT '角色对用户的专属称呼',
    intimacyLevel           INTEGER      NOT NULL DEFAULT 0                 COMMENT '亲密度 0-100',
    establishedAt           TIMESTAMP    NULL     DEFAULT NULL               COMMENT '关系建立时间',
    isDeleted               TINYINT(1)   NOT NULL DEFAULT 0                 COMMENT '软删除标记',
    createdBy               VARCHAR(64)  NOT NULL DEFAULT ''                COMMENT '创建人ID',
    updatedBy               VARCHAR(64)  NOT NULL DEFAULT ''                COMMENT '更新人ID',
    createdAt               TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    updatedAt               TIMESTAMP    NULL     DEFAULT NULL               COMMENT '更新时间',

    UNIQUE (userId, characterId)
) COMMENT '用户-角色关系表';

-- 记忆表（第 2/3 层）
CREATE TABLE IF NOT EXISTS memories (
    id                      BIGINT       NOT NULL AUTO_INCREMENT PRIMARY KEY COMMENT '记忆ID',
    userId                  BIGINT       NOT NULL DEFAULT 0                 COMMENT '用户ID',
    characterId             BIGINT       NOT NULL DEFAULT 0                 COMMENT '角色ID',
    memoryType              VARCHAR(32)  NOT NULL DEFAULT 'FACT'            COMMENT '记忆类型：SUMMARY / FACT / EVENT',
    content                 TEXT         NOT NULL                           COMMENT '记忆内容',
    importance              INTEGER      NOT NULL DEFAULT 5                 COMMENT '重要性 0-10，决定是否注入Prompt',
    category                VARCHAR(32)  NOT NULL DEFAULT '习惯'            COMMENT '分类：称呼 / 习惯 / 事件 / 人物',
    isUserEdited            TINYINT(1)   NOT NULL DEFAULT 0                 COMMENT '是否用户手动编辑（优先级高于AI提取）',
    isDeleted               TINYINT(1)   NOT NULL DEFAULT 0                 COMMENT '软删除标记',
    createdBy               VARCHAR(64)  NOT NULL DEFAULT ''                COMMENT '创建人ID',
    updatedBy               VARCHAR(64)  NOT NULL DEFAULT ''                COMMENT '更新人ID',
    updatedAt               TIMESTAMP    NULL     DEFAULT NULL               COMMENT '最后更新时间',
    createdAt               TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',

    INDEX idx_memories_user_char (userId, characterId),
    INDEX idx_memories_type (memoryType)
) COMMENT '记忆表（第 2/3 层：摘要/事实/事件）';

-- 订阅记录
CREATE TABLE IF NOT EXISTS subscriptions (
    id                      BIGINT       NOT NULL AUTO_INCREMENT PRIMARY KEY COMMENT '订阅ID',
    userId                  BIGINT       NOT NULL DEFAULT 0                 COMMENT '用户ID',
    plan                    VARCHAR(32)  NOT NULL DEFAULT 'MONTHLY'         COMMENT '套餐：MONTHLY / QUARTERLY / ESTABLISH_RELATION',
    amount                  INTEGER      NOT NULL DEFAULT 0                 COMMENT '金额（单位：分，1元=100分）',
    startedAt               TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '订阅开始时间',
    expiresAt               TIMESTAMP    NULL     DEFAULT NULL               COMMENT '订阅过期时间',
    autoRenew               TINYINT(1)   NOT NULL DEFAULT 0                 COMMENT '是否自动续费',
    orderId                 VARCHAR(64)  NOT NULL DEFAULT ''                COMMENT '关联订单号',
    paymentMethod           VARCHAR(16)  NOT NULL DEFAULT ''                COMMENT '支付方式：wechat / alipay',
    paymentParams           JSON         NULL     DEFAULT NULL               COMMENT '支付参数（预下单返回的参数JSON，默认空对象，由应用层初始化为{}）',
    transactionId           VARCHAR(64)  NOT NULL DEFAULT ''                COMMENT '支付交易号',
    isDeleted               TINYINT(1)   NOT NULL DEFAULT 0                 COMMENT '软删除标记',
    createdBy               VARCHAR(64)  NOT NULL DEFAULT ''                COMMENT '创建人ID',
    updatedBy               VARCHAR(64)  NOT NULL DEFAULT ''                COMMENT '更新人ID',
    createdAt               TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    updatedAt               TIMESTAMP    NULL     DEFAULT NULL               COMMENT '更新时间'
) COMMENT '订阅记录表';

-- 用户设置表
CREATE TABLE IF NOT EXISTS user_settings (
    id                      BIGINT       NOT NULL AUTO_INCREMENT PRIMARY KEY COMMENT '设置ID',
    userId                  BIGINT       NOT NULL UNIQUE                    COMMENT '用户ID',
    notificationPushEnabled              TINYINT(1)   NOT NULL DEFAULT 1     COMMENT '允许推送通知',
    notificationNewMessage              TINYINT(1)   NOT NULL DEFAULT 1     COMMENT '新消息通知',
    notificationCharacterProactive      TINYINT(1)   NOT NULL DEFAULT 1     COMMENT '角色主动联系通知',
    notificationRelationshipUpdate       TINYINT(1)   NOT NULL DEFAULT 1     COMMENT '关系变更通知',
    notificationSubscriptionAlerts       TINYINT(1)   NOT NULL DEFAULT 1     COMMENT '订阅相关通知',
    notificationMarketing               TINYINT(1)   NOT NULL DEFAULT 0     COMMENT '营销通知',
    notificationSoundEnabled             TINYINT(1)   NOT NULL DEFAULT 1     COMMENT '声音提醒',
    notificationVibrationEnabled         TINYINT(1)   NOT NULL DEFAULT 1     COMMENT '震动提醒',
    quietHoursEnabled                   TINYINT(1)   NOT NULL DEFAULT 0     COMMENT '免打扰时段开关',
    quietHoursStart                     VARCHAR(5)   NOT NULL DEFAULT '22:00' COMMENT '免打扰开始时间（HH:mm）',
    quietHoursEnd                       VARCHAR(5)   NOT NULL DEFAULT '08:00' COMMENT '免打扰结束时间（HH:mm）',
    privacyDataCollection               TINYINT(1)   NOT NULL DEFAULT 1     COMMENT '允许数据收集',
    privacyPersonalizedRecommendation   TINYINT(1)   NOT NULL DEFAULT 1     COMMENT '允许个性化推荐',
    createdBy               VARCHAR(64)  NOT NULL DEFAULT ''                COMMENT '创建人ID',
    updatedBy               VARCHAR(64)  NOT NULL DEFAULT ''                COMMENT '更新人ID',
    isDeleted               TINYINT(1)   NOT NULL DEFAULT 0                 COMMENT '软删除标记',
    createdAt               TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    updatedAt               TIMESTAMP    NULL     DEFAULT NULL               COMMENT '更新时间',

    INDEX idx_user_settings_user (userId)) COMMENT '用户设置表';

-- 反馈表
CREATE TABLE IF NOT EXISTS feedbacks (
    id                      BIGINT       NOT NULL AUTO_INCREMENT PRIMARY KEY COMMENT '反馈ID',
    userId                  BIGINT       NOT NULL DEFAULT 0                 COMMENT '用户ID',
    category                VARCHAR(32)  NOT NULL DEFAULT 'other'           COMMENT '反馈类别：bug / feature / content_report / other',
    content                 TEXT         NOT NULL                           COMMENT '反馈内容',
    contact                 VARCHAR(128) NOT NULL DEFAULT ''                COMMENT '联系方式（可选）',
    createdBy               VARCHAR(64)  NOT NULL DEFAULT ''                COMMENT '创建人ID',
    updatedBy               VARCHAR(64)  NOT NULL DEFAULT ''                COMMENT '更新人ID',
    isDeleted               TINYINT(1)   NOT NULL DEFAULT 0                 COMMENT '软删除标记',
    createdAt               TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    updatedAt               TIMESTAMP    NULL     DEFAULT NULL               COMMENT '更新时间',
    INDEX idx_feedbacks_user (userId)) COMMENT '反馈表';

-- 推送Token表
CREATE TABLE IF NOT EXISTS push_tokens (
    id                      BIGINT       NOT NULL AUTO_INCREMENT PRIMARY KEY COMMENT 'Token ID',
    userId                  BIGINT       NOT NULL DEFAULT 0                 COMMENT '用户ID',
    token                   VARCHAR(512) NOT NULL DEFAULT ''                COMMENT '推送Token',
    platform                VARCHAR(16)  NOT NULL DEFAULT 'apns'            COMMENT '平台：apns / fcm',
    deviceId                VARCHAR(128) NOT NULL DEFAULT ''                COMMENT '设备唯一标识',
    createdBy               VARCHAR(64)  NOT NULL DEFAULT ''                COMMENT '创建人ID',
    updatedBy               VARCHAR(64)  NOT NULL DEFAULT ''                COMMENT '更新人ID',
    isDeleted               TINYINT(1)   NOT NULL DEFAULT 0                 COMMENT '软删除标记',
    createdAt               TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    updatedAt               TIMESTAMP    NULL     DEFAULT NULL               COMMENT '更新时间',

    UNIQUE (userId, deviceId),    INDEX idx_push_tokens_user (userId)
) COMMENT '推送Token表';

-- 订单表
CREATE TABLE IF NOT EXISTS orders (
    id                      BIGINT       NOT NULL AUTO_INCREMENT PRIMARY KEY COMMENT '订单ID',
    userId                  BIGINT       NOT NULL DEFAULT 0                 COMMENT '用户ID',
    orderId                 VARCHAR(64)  NOT NULL UNIQUE                    COMMENT '订单号（唯一）',
    planType                VARCHAR(32)  NOT NULL DEFAULT 'monthly'         COMMENT '套餐类型：monthly / quarterly / relation',
    amount                  INTEGER      NOT NULL DEFAULT 0                 COMMENT '金额（单位：分，1元=100分）',
    paymentMethod           VARCHAR(16)  NOT NULL DEFAULT ''                COMMENT '支付方式：wechat / alipay',
    paymentParams           JSON         NULL     DEFAULT NULL               COMMENT '支付参数（预下单返回JSON，默认空对象，由应用层初始化为{}）',
    transactionId           VARCHAR(64)  NOT NULL DEFAULT ''                COMMENT '支付交易号',
    status                  VARCHAR(16)  NOT NULL DEFAULT 'PENDING'         COMMENT '订单状态：PENDING / PAID / EXPIRED / CANCELLED',
    characterId             BIGINT       NULL     DEFAULT NULL               COMMENT '角色ID（仅relation套餐）',
    isDeleted               TINYINT(1)   NOT NULL DEFAULT 0                 COMMENT '软删除标记',
    createdBy               VARCHAR(64)  NOT NULL DEFAULT ''                COMMENT '创建人ID',
    updatedBy               VARCHAR(64)  NOT NULL DEFAULT ''                COMMENT '更新人ID',
    createdAt               TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    updatedAt               TIMESTAMP    NULL     DEFAULT NULL               COMMENT '更新时间',
    paidAt                  TIMESTAMP    NULL     DEFAULT NULL               COMMENT '支付时间',
    expiredAt               TIMESTAMP    NULL     DEFAULT NULL               COMMENT '过期时间',

    INDEX idx_orders_user (userId),    INDEX idx_orders_status (userId, status)
) COMMENT '订单表';


