/// 月下 · 时间格式化工具
///
/// 统一聊天列表、消息列表等场景的时间显示逻辑
library;

/// 格式化聊天时间
///
/// 规则：
/// - 1分钟内 → "刚刚"
/// - 1小时内 → "X分钟前"
/// - 今天内 → "X小时前"
/// - 7天内 → "X天前"
/// - 更早 → "M月D日"
String formatChatTime(DateTime time) {
  final now = DateTime.now();
  final diff = now.difference(time);

  if (diff.inDays == 0 && diff.inHours == 0 && diff.inMinutes < 1) {
    return '刚刚';
  }
  if (diff.inDays == 0 && diff.inHours == 0) {
    return '${diff.inMinutes}分钟前';
  }
  if (diff.inDays == 0) {
    return '${diff.inHours}小时前';
  }
  if (diff.inDays < 7) {
    return '${diff.inDays}天前';
  }
  return '${time.month}月${time.day}日';
}
