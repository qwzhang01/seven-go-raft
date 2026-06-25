import 'package:flutter/material.dart';

/// 月下 · 配色 Token
/// 品牌：月下 — 花前月下的月下
/// 核心关键词：月光、温柔、安静、期待

class YueColors {
  YueColors._();

  // ── 主色系 ──
  /// 主色 — 按钮、Tab 选中、主标题
  static const Color primary = Color(0xFF2B3A4E);

  /// 主色浅 — hover 态、次要按钮背景
  static const Color primaryLight = Color(0xFF4A5A6E);

  // ── 强调色 ──
  /// 强调色 — ♥、未读、会员标识、月牙符号（不超过界面 10%）
  static const Color accent = Color(0xFFD4A853);

  // ── 背景 & 表面 ──
  /// 全局底色 — 月光白
  static const Color background = Color(0xFFF5F0E8);

  /// 卡片/气泡 — AI 气泡用白
  static const Color surface = Color(0xFFFFFFFF);

  /// 暖卡片 — 场景标识条
  static const Color surfaceWarm = Color(0xFFF0EBE0);

  // ── 气泡 ──
  /// 用户气泡 — 月光暖灰色（右对齐）
  static const Color bubbleSelf = Color(0xFFE8E0D5);

  /// AI 气泡 — 白色，带浅灰边框
  static const Color bubbleAi = Color(0xFFFFFFFF);

  // ── 文字 ──
  /// 主文字 — 正文、角色名
  static const Color textPrimary = Color(0xFF2B3A4E);

  /// 次文字 — 时间、简介、辅助信息
  static const Color textSecondary = Color(0xFF7A8A9A);

  /// 弱文字 — placeholder、禁用态
  static const Color textTertiary = Color(0xFFA0ADBB);

  // ── 其他 ──
  /// 分割线 — 极淡月光色
  static const Color divider = Color(0xFFEBE5DA);

  /// 动作描述 — 斜体、暮色蓝灰、无气泡
  static const Color actionText = Color(0xFF7A8A9A);

  /// 警示红 — 删除、举报、退出
  static const Color danger = Color(0xFFC4545C);

  /// 遮罩 — 浮层/弹窗背景
  static const Color mask = Color.fromRGBO(27, 42, 62, 0.5);
}
