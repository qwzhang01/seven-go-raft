/// 月下 · 间距系统
/// 4px 基准递增
library;

class YueSpacing {
  YueSpacing._();

  static const double xs = 4;   // 极小间距（标签内 padding）
  static const double sm = 8;   // 小间距（列表项内元素间）
  static const double md = 12;  // 中间距（卡片内边距）
  static const double lg = 16;  // 标准间距（列表项间距、页面 padding）
  static const double xl = 24;  // 大间距（区块间隔）
  static const double xxl = 32; // 超大间距（页面级区块）
  static const double xxxl = 48;// 最大间距（页面顶部留白）
}

/// 圆角体系
class YueRadius {
  YueRadius._();

  static const double sm = 8;   // 按钮
  static const double md = 12;  // 卡片
  static const double lg = 16;  // 聊天气泡
  static const double full = 999; // 药丸形
}
