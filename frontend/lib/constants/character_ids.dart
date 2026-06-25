/// 月下 · 角色 ID 常量
///
/// 集中管理所有角色 ID，避免在代码中硬编码字符串比较。
/// 当后端角色 ID 变更时只需修改此文件。
library;

class CharacterIds {
  CharacterIds._();

  /// 纪深 — 咖啡师
  static const String jiShen = '1';

  /// 鹿鸣 — 驻唱吉他手
  static const String luMing = '2';

  /// 顾时安 — 产品总监常客
  static const String guShiAn = '3';

  /// 沈知舟 — 自由作家
  static const String shenZhiZhou = '4';
}
