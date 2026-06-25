import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/colors.dart';
import '../theme/spacing.dart';
import '../theme/typography.dart';

/// 月下 · 引导页（仅首次显示）
/// 3 个场景叙事：下班 → 路上 → 进门
class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final _pageController = PageController();
  int _currentPage = 0;

  static const _scenes = [
    _SceneData(
      title: '今天又加班了',
      subtitle: '你合上笔记本，揉了揉眉心。\n这一天说了太多话，又好像什么都没说。',
      backgroundColor: Color(0xFF3A4A5E),
      sceneType: _SceneType.laptop,
    ),
    _SceneData(
      title: '不是下班回家的路',
      subtitle: '你没想那么多，只是想多走一会儿。\n然后你看到了这间咖啡馆。\n门上的灯是暖金色的。\n有人在弹吉他。',
      backgroundColor: Color(0xFF1A2535),
      sceneType: _SceneType.nightWalk,
    ),
    _SceneData(
      title: '你推开门。风铃响了。',
      subtitle: '咖啡师抬头看了你一眼。\n歌手停了一下手指。\n有人合上了笔记本。\n角落里的人抬起头。\n\n他们没说「欢迎光临」。\n但好像一直在等你来。',
      backgroundColor: Color(0xFF2A2220),
      sceneType: _SceneType.cafe,
    ),
    _SceneData(
      title: '月下',
      subtitle: '月下有酒，陪你天涯一味',
      backgroundColor: Color(0xFF0A0F1A),
      sceneType: _SceneType.logo,
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _complete() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('onboarding_done', true);
    if (mounted) context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // 场景 PageView
          PageView.builder(
            controller: _pageController,
            itemCount: _scenes.length,
            onPageChanged: (i) => setState(() => _currentPage = i),
            itemBuilder: (_, i) => _buildScene(_scenes[i]),
          ),

          // 跳过按钮
          Positioned(
            top: 48,
            right: YueSpacing.lg,
            child: TextButton(
              onPressed: _complete,
              child: Text(
                '跳过',
                style: YueTypography.caption.copyWith(
                  color: Colors.white.withOpacity(0.6),
                ),
              ),
            ),
          ),

          // 底部：指示器 + 按钮
          Positioned(
            bottom: 60,
            left: 0,
            right: 0,
            child: Column(
              children: [
                // 页面指示器
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(_scenes.length, (i) {
                    return AnimatedContainer(
                      duration: 300.ms,
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: i == _currentPage ? 24 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: i == _currentPage
                            ? YueColors.accent
                            : Colors.white.withOpacity(0.3),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    );
                  }),
                ),

                const SizedBox(height: YueSpacing.xxl),

                // 按钮
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: YueSpacing.xxl),
                  child: SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: _currentPage == _scenes.length - 1
                          ? _complete
                          : () => _pageController.nextPage(
                                duration: 400.ms,
                                curve: Curves.easeInOut,
                              ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: YueColors.accent,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(YueRadius.full),
                        ),
                      ),
                      child: Text(
                        _currentPage == _scenes.length - 1 ? '开启月下' : '继续',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScene(_SceneData scene) {
    if (scene.sceneType == _SceneType.nightWalk) {
      return _buildNightWalkScene(scene);
    }
    if (scene.sceneType == _SceneType.cafe) {
      return _buildCafeScene(scene);
    }
    if (scene.sceneType == _SceneType.logo) {
      return _buildLogoScene(scene);
    }
    return Container(
      color: scene.backgroundColor,
      child: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Spacer(flex: 3),
            if (scene.sceneType == _SceneType.laptop)
              const _LaptopTypingAnimation(),
            const SizedBox(height: YueSpacing.xxxl),
            Text(
              scene.title,
              style: YueTypography.h1.copyWith(color: Colors.white),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: YueSpacing.lg),
            Text(
              scene.subtitle,
              style: YueTypography.caption.copyWith(
                color: Colors.white.withOpacity(0.7),
                height: 1.8,
              ),
              textAlign: TextAlign.center,
            ),
            const Spacer(flex: 4),
          ],
        ),
      ),
    );
  }

  /// 第二幕：夜路孤行 — 全屏沉浸式场景
  /// 苍穹广袤 + 月亮 + 稀疏花朵 + 行人剪影 + 长影子 + 远处咖啡馆
  Widget _buildNightWalkScene(_SceneData scene) {
    return Container(
      color: scene.backgroundColor,
      child: SafeArea(
        child: Stack(
          children: [
            // ── 全屏夜景画 ──
            const _NightWalkIllustration(),

            // ── 文字区（底部） ──
            Positioned(
              left: YueSpacing.xxl,
              right: YueSpacing.xxl,
              bottom: 120,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    scene.title,
                    style: YueTypography.h1.copyWith(
                      color: Colors.white,
                      fontSize: 24,
                    ),
                  ),
                  const SizedBox(height: YueSpacing.lg),
                  Text(
                    scene.subtitle,
                    style: YueTypography.caption.copyWith(
                      color: Colors.white.withOpacity(0.7),
                      height: 1.8,
                    ),
                  ),
                ],
              ).animate().fadeIn(duration: 800.ms, delay: 600.ms).moveY(
                    begin: 12,
                    end: 0,
                    duration: 800.ms,
                    delay: 600.ms,
                  ),
            ),
          ],
        ),
      ),
    );
  }

  /// 第三幕：咖啡馆 — 全屏沉浸式场景
  /// 推门进入，暖光内部，4 个人各怀心事，却都在等你
  Widget _buildCafeScene(_SceneData scene) {
    return Container(
      color: scene.backgroundColor,
      child: SafeArea(
        child: Stack(
          children: [
            // ── 全屏咖啡馆内部画 ──
            const _CafeIllustration(),

            // ── 文字区（底部） ──
            Positioned(
              left: YueSpacing.xxl,
              right: YueSpacing.xxl,
              bottom: 120,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    scene.title,
                    style: YueTypography.h1.copyWith(
                      color: const Color(0xFFD4A853),
                      fontSize: 22,
                    ),
                  ),
                  const SizedBox(height: YueSpacing.lg),
                  Text(
                    scene.subtitle,
                    style: YueTypography.caption.copyWith(
                      color: Colors.white.withOpacity(0.65),
                      height: 1.8,
                    ),
                  ),
                ],
              ).animate().fadeIn(duration: 800.ms, delay: 600.ms).moveY(
                    begin: 12,
                    end: 0,
                    duration: 800.ms,
                    delay: 600.ms,
                  ),
            ),
          ],
        ),
      ),
    );
  }

  /// 第四幕：Logo + Slogan — 品牌 reveals 场景
  /// 中央满月 + App 名称「月下」+ slogan「月下有酒，陪你天涯一味」
  ///
  /// 情绪设计：
  /// 第三幕你被4个人看见，第四幕你被月亮看见。
  /// 月亮一直都在，不需要推门，不需要风铃。
  /// 从故事回到品牌，从热闹回到宁静，情绪是释然 + 期待。
  Widget _buildLogoScene(_SceneData scene) {
    return Container(
      color: scene.backgroundColor,
      child: SafeArea(
        child: Stack(
          children: [
            // ── 全屏 Logo 场景插画 ──
            const _LogoIllustration(),

            // ── 文字区（居中，与月亮融为一体）──
            Positioned(
              left: 0,
              right: 0,
              bottom: 140,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // 「月下」— 品牌名，暖白色，与月亮呼应
                  Text(
                    scene.title,
                    style: YueTypography.h1.copyWith(
                      color: Colors.white.withOpacity(0.95),
                      fontSize: 36,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 8, // 宽字距，东方韵味
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 14),
                  // Slogan — 暖金色，低于标题，含蓄地承诺
                  Text(
                    scene.subtitle,
                    style: YueTypography.caption.copyWith(
                      color: const Color(0xFFD4A853).withOpacity(0.80),
                      height: 1.8,
                      fontSize: 15,
                      letterSpacing: 2,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ).animate().fadeIn(duration: 1000.ms, delay: 800.ms).moveY(
                    begin: 16,
                    end: 0,
                    duration: 800.ms,
                    delay: 800.ms,
                    curve: Curves.easeOutCubic,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── 抽象笔记本电脑 + 打字闪烁动画 ───

/// 场景类型
enum _SceneType { laptop, nightWalk, cafe, logo }

/// 场景数据
class _SceneData {
  final String title;
  final String subtitle;
  final Color backgroundColor;
  final _SceneType sceneType;

  const _SceneData({
    required this.title,
    required this.subtitle,
    required this.backgroundColor,
    required this.sceneType,
  });
}

/// 抽象笔记本电脑打字动画
/// 纯 CustomPainter 绘制，屏幕上有文字行 + 闪烁光标
class _LaptopTypingAnimation extends StatefulWidget {
  const _LaptopTypingAnimation();

  @override
  State<_LaptopTypingAnimation> createState() => _LaptopTypingAnimationState();
}

class _LaptopTypingAnimationState extends State<_LaptopTypingAnimation>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (_, __) => CustomPaint(
        size: const Size(200, 170),
        painter: _LaptopPainter(progress: _controller.value),
      ),
    ).animate().fadeIn(duration: 800.ms, delay: 200.ms).scale(
          begin: const Offset(0.9, 0.9),
          end: const Offset(1.0, 1.0),
          duration: 600.ms,
          delay: 200.ms,
        );
  }
}

/// 抽象笔记本电脑绘制器
/// - 屏幕区域：圆角矩形，深色底，内有代码行 + 闪烁光标
/// - 底座区域：梯形键盘底座
/// - 屏幕微弱发光效果
class _LaptopPainter extends CustomPainter {
  final double progress;

  _LaptopPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // ── 尺寸定义 ──
    final screenRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.08, 0, w * 0.84, h * 0.68),
      const Radius.circular(10),
    );
    final baseTop = h * 0.68;
    final baseRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, baseTop, w, h * 0.08),
      const Radius.circular(4),
    );

    // ── 屏幕外发光 ──
    final glowPaint = Paint()
      ..color = const Color(0xFF5A7A9E).withOpacity(0.15)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 20);
    canvas.drawRRect(screenRect.inflate(12), glowPaint);

    // ── 屏幕边框 ──
    final borderPaint = Paint()
      ..color = const Color(0xFF6A7A8E).withOpacity(0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawRRect(screenRect, borderPaint);

    // ── 屏幕底色 ──
    final screenBgPaint = Paint()..color = const Color(0xFF1E2D3D);
    canvas.drawRRect(screenRect, screenBgPaint);

    // ── 代码行（模拟打字进度）──
    final linePaint = Paint()..color = const Color(0xFF4A6A8A).withOpacity(0.5);
    final linePaintActive = Paint()..color = const Color(0xFF7AACCC).withOpacity(0.7);
    final lineHeight = 4.0;
    final lineGap = 10.0;
    final linesLeft = w * 0.16;
    final linesTop = h * 0.12;
    final maxLineWidth = w * 0.60;

    // 4 行代码，用 progress 控制逐行出现
    final lineProgress = progress * 4; // 0~4
    for (int i = 0; i < 4; i++) {
      final y = linesTop + i * lineGap;
      if (i < lineProgress.floor()) {
        // 已完成行
        final lineW = maxLineWidth * (0.4 + 0.6 * ((i * 37 % 7) / 7));
        canvas.drawRect(
          Rect.fromLTWH(linesLeft, y, lineW, lineHeight),
          linePaint,
        );
      } else if (i == lineProgress.floor()) {
        // 当前正在打的行
        final frac = lineProgress - lineProgress.floor();
        final lineW = maxLineWidth * frac * (0.5 + 0.5 * ((i * 53 % 5) / 5));
        canvas.drawRect(
          Rect.fromLTWH(linesLeft, y, lineW, lineHeight),
          linePaintActive,
        );

        // ── 闪烁光标 ──
        final cursorOn = sin(progress * pi * 6) > 0;
        if (cursorOn) {
          final cursorX = linesLeft + lineW + 3;
          final cursorPaint = Paint()
            ..color = const Color(0xFFD4A853).withOpacity(0.9);
          canvas.drawRect(
            Rect.fromLTWH(cursorX, y - 1, 2, lineHeight + 2),
            cursorPaint,
          );
        }
      }
    }

    // ── 底座 ──
    final basePaint = Paint()..color = const Color(0xFF4A5A6E).withOpacity(0.7);
    canvas.drawRRect(baseRect, basePaint);

    // 底座上的键盘线装饰
    final keyLinePaint = Paint()
      ..color = const Color(0xFF5A6A7E).withOpacity(0.4)
      ..strokeWidth = 1;
    for (int i = 0; i < 3; i++) {
      final y = baseTop + 3.0 + i * 3.5;
      canvas.drawLine(
        Offset(w * 0.2, y),
        Offset(w * 0.8, y),
        keyLinePaint,
      );
    }

    // ── 屏幕顶部小圆点（摄像头）──
    final dotPaint = Paint()..color = const Color(0xFF3A4A5E);
    canvas.drawCircle(Offset(w * 0.5, h * 0.035), 2, dotPaint);
  }

  @override
  bool shouldRepaint(covariant _LaptopPainter old) =>
      old.progress != progress;
}

// ─── 第二幕：夜路孤行 — 全屏沉浸式场景 ───

/// 夜路孤行全屏场景
/// 叠加层次：月亮图片 → CustomPainter（苍穹、路、花、人、影子、咖啡馆）
class _NightWalkIllustration extends StatefulWidget {
  const _NightWalkIllustration();

  @override
  State<_NightWalkIllustration> createState() => _NightWalkIllustrationState();
}

class _NightWalkIllustrationState extends State<_NightWalkIllustration>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 8000),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox.expand(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (_, __) => Stack(
          fit: StackFit.expand,
          children: [
            // 月亮图片（右上方）
            Positioned(
              top: 40,
              right: 40,
              child: Image.asset(
                'assets/images/moon.png',
                width: 90,
                height: 90,
                fit: BoxFit.contain,
              ).animate().fadeIn(duration: 1200.ms, delay: 300.ms),
            ),

            // 全屏 CustomPainter 场景
            CustomPaint(
              size: Size.infinite,
              painter: _NightWalkPainter(
                progress: _controller.value,
              ),
            ),
          ],
        ),
      ),
    ).animate().fadeIn(duration: 600.ms);
  }
}

/// 夜路场景绘制器
///
/// 绘制层次（从后到前）：
/// 1. 苍穹星空 — 稀疏的小星点
/// 2. 远山轮廓 — 层叠的深色山脉
/// 3. 地面/路 — 向观者延伸的路
/// 4. 路边稀疏花朵 — 微弱发光的小花
/// 5. 远处咖啡馆 — 暖金色灯光的小屋
/// 6. 行人剪影 — 月光下的小人
/// 7. 长长的影子 — 月光投射的影子
class _NightWalkPainter extends CustomPainter {
  final double progress;

  _NightWalkPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // ── 1. 苍穹星空 ──
    _drawStars(canvas, w, h);

    // ── 2. 远山轮廓 ──
    _drawMountains(canvas, w, h);

    // ── 3. 地面/路 ──
    _drawRoad(canvas, w, h);

    // ── 4. 路边稀疏花朵 ──
    _drawFlowers(canvas, w, h);

    // ── 5. 远处咖啡馆 ──
    _drawCafe(canvas, w, h);

    // ── 6. 行人剪影 + 影子 ──
    _drawWalker(canvas, w, h);
  }

  /// 绘制稀疏的星空
  void _drawStars(Canvas canvas, double w, double h) {
    final starPaint = Paint()..color = Colors.white;
    // 用固定种子生成伪随机星星位置
    final stars = [
      [0.12, 0.05], [0.28, 0.08], [0.45, 0.03], [0.55, 0.12],
      [0.72, 0.06], [0.85, 0.10], [0.08, 0.15], [0.35, 0.18],
      [0.62, 0.15], [0.78, 0.20], [0.92, 0.04], [0.18, 0.22],
      [0.48, 0.22], [0.05, 0.28], [0.38, 0.25], [0.68, 0.25],
      [0.82, 0.28], [0.15, 0.32], [0.52, 0.30], [0.90, 0.15],
    ];

    for (int i = 0; i < stars.length; i++) {
      final x = stars[i][0] * w;
      final y = stars[i][1] * h;
      // 星星微弱闪烁
      final twinkle = sin(progress * pi * 2 + i * 1.3) * 0.3 + 0.7;
      final radius = (i % 3 == 0) ? 1.2 : 0.8;
      starPaint.color = Colors.white.withOpacity(0.4 * twinkle);
      canvas.drawCircle(Offset(x, y), radius, starPaint);
    }
  }

  /// 绘制远山轮廓
  void _drawMountains(Canvas canvas, double w, double h) {
    // 远山1 — 最远，最淡
    final m1 = Path();
    m1.moveTo(0, h * 0.48);
    m1.lineTo(w * 0.15, h * 0.38);
    m1.lineTo(w * 0.30, h * 0.42);
    m1.lineTo(w * 0.45, h * 0.35);
    m1.lineTo(w * 0.60, h * 0.40);
    m1.lineTo(w * 0.75, h * 0.36);
    m1.lineTo(w * 0.90, h * 0.42);
    m1.lineTo(w, h * 0.45);
    m1.lineTo(w, h * 0.55);
    m1.lineTo(0, h * 0.55);
    m1.close();
    canvas.drawPath(
      m1,
      Paint()..color = const Color(0xFF1E2E40).withOpacity(0.6),
    );

    // 远山2 — 中间层
    final m2 = Path();
    m2.moveTo(0, h * 0.52);
    m2.lineTo(w * 0.10, h * 0.44);
    m2.lineTo(w * 0.25, h * 0.48);
    m2.lineTo(w * 0.40, h * 0.42);
    m2.lineTo(w * 0.55, h * 0.47);
    m2.lineTo(w * 0.70, h * 0.43);
    m2.lineTo(w * 0.85, h * 0.48);
    m2.lineTo(w, h * 0.50);
    m2.lineTo(w, h * 0.58);
    m2.lineTo(0, h * 0.58);
    m2.close();
    canvas.drawPath(
      m2,
      Paint()..color = const Color(0xFF1A2A3A).withOpacity(0.7),
    );

    // 近丘 — 最前，最暗
    final m3 = Path();
    m3.moveTo(0, h * 0.56);
    m3.lineTo(w * 0.20, h * 0.50);
    m3.lineTo(w * 0.40, h * 0.54);
    m3.lineTo(w * 0.60, h * 0.51);
    m3.lineTo(w * 0.80, h * 0.55);
    m3.lineTo(w, h * 0.53);
    m3.lineTo(w, h * 0.62);
    m3.lineTo(0, h * 0.62);
    m3.close();
    canvas.drawPath(
      m3,
      Paint()..color = const Color(0xFF162535).withOpacity(0.8),
    );
  }

  /// 绘制路
  void _drawRoad(Canvas canvas, double w, double h) {
    // 地面基色
    final groundPaint = Paint()..color = const Color(0xFF101D2A);
    canvas.drawRect(
      Rect.fromLTWH(0, h * 0.58, w, h * 0.42),
      groundPaint,
    );

    // 路 — 透视效果，从远处窄到近处宽
    final roadPath = Path();
    final vanishX = w * 0.72; // 灭点 x（咖啡馆方向偏右）
    final vanishY = h * 0.56; // 灭点 y

    roadPath.moveTo(vanishX, vanishY); // 远端点
    roadPath.lineTo(w * 0.25, h); // 左下
    roadPath.lineTo(w * 0.60, h); // 右下
    roadPath.close();

    canvas.drawPath(
      roadPath,
      Paint()..color = const Color(0xFF182838),
    );

    // 路面细微纹理线（透视缩短）
    final linePaint = Paint()
      ..color = const Color(0xFF1E3045).withOpacity(0.3)
      ..strokeWidth = 1;

    for (int i = 1; i <= 5; i++) {
      final t = i / 6;
      final y = vanishY + (h - vanishY) * t * t; // 非线性分布，远处密近处疏
      final leftX = vanishX + (w * 0.25 - vanishX) * t * t;
      final rightX = vanishX + (w * 0.60 - vanishX) * t * t;
      canvas.drawLine(Offset(leftX, y), Offset(rightX, y), linePaint);
    }
  }

  /// 绘制路边稀疏花朵
  void _drawFlowers(Canvas canvas, double w, double h) {
    // 花朵位置（路边两侧，稀疏分布）
    final flowers = [
      [0.30, 0.72, 0.7], // [x, y, brightness]
      [0.22, 0.82, 0.5],
      [0.55, 0.68, 0.6],
      [0.48, 0.78, 0.4],
      [0.62, 0.85, 0.3],
      [0.35, 0.90, 0.5],
    ];

    for (int i = 0; i < flowers.length; i++) {
      final fx = flowers[i][0] * w;
      final fy = flowers[i][1] * h;
      final brightness = flowers[i][2];

      // 花朵微弱呼吸
      final breath = sin(progress * pi * 2 + i * 2.1) * 0.15 + 0.85;
      final alpha = brightness * breath;

      // 发光晕
      final glowPaint = Paint()
        ..color = const Color(0xFFD4A853).withOpacity(0.08 * alpha)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
      canvas.drawCircle(Offset(fx, fy), 8, glowPaint);

      // 花茎
      final stemPaint = Paint()
        ..color = const Color(0xFF3A5A4A).withOpacity(0.5 * alpha)
        ..strokeWidth = 1;
      canvas.drawLine(Offset(fx, fy), Offset(fx, fy + 10), stemPaint);

      // 花朵（3 片小花瓣）
      final petalPaint = Paint()
        ..color = const Color(0xFFD4A853).withOpacity(0.4 * alpha);
      for (int p = 0; p < 3; p++) {
        final angle = p * pi * 2 / 3 - pi / 2;
        final px = fx + cos(angle) * 3;
        final py = fy + sin(angle) * 3;
        canvas.drawCircle(Offset(px, py), 2, petalPaint);
      }

      // 花心
      final centerPaint = Paint()
        ..color = const Color(0xFFD4A853).withOpacity(0.6 * alpha);
      canvas.drawCircle(Offset(fx, fy), 1.5, centerPaint);
    }
  }

  /// 绘制远处咖啡馆
  void _drawCafe(Canvas canvas, double w, double h) {
    final cx = w * 0.72; // 咖啡馆中心 x
    final cy = h * 0.52; // 咖啡馆基线 y
    final cw = 36.0; // 宽
    final ch = 28.0; // 高

    // 咖啡馆暖光晕（关键视觉焦点）
    final glowPulse = sin(progress * pi * 2) * 0.1 + 0.9;
    final cafeGlowPaint = Paint()
      ..color = const Color(0xFFD4A853).withOpacity(0.12 * glowPulse)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 25);
    canvas.drawCircle(Offset(cx, cy - ch * 0.3), 40, cafeGlowPaint);

    // 屋体
    final bodyPaint = Paint()..color = const Color(0xFF2A3A4A);
    canvas.drawRect(
      Rect.fromLTWH(cx - cw / 2, cy - ch, cw, ch),
      bodyPaint,
    );

    // 屋顶（三角形）
    final roofPath = Path();
    roofPath.moveTo(cx - cw / 2 - 4, cy - ch);
    roofPath.lineTo(cx, cy - ch - 16);
    roofPath.lineTo(cx + cw / 2 + 4, cy - ch);
    roofPath.close();
    canvas.drawPath(
      roofPath,
      Paint()..color = const Color(0xFF22334A),
    );

    // 门（暖金色灯光溢出）
    final doorPaint = Paint()..color = const Color(0xFFD4A853).withOpacity(0.7 * glowPulse);
    canvas.drawRect(
      Rect.fromLTWH(cx - 5, cy - 14, 10, 14),
      doorPaint,
    );

    // 门上方灯光散射
    final lightScatterPaint = Paint()
      ..color = const Color(0xFFD4A853).withOpacity(0.15 * glowPulse)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    canvas.drawRect(
      Rect.fromLTWH(cx - 10, cy - 20, 20, 24),
      lightScatterPaint,
    );

    // 窗户（左）
    final windowPaint = Paint()..color = const Color(0xFFD4A853).withOpacity(0.5 * glowPulse);
    canvas.drawRect(
      Rect.fromLTWH(cx - cw / 2 + 3, cy - ch + 6, 7, 6),
      windowPaint,
    );

    // 窗户（右）
    canvas.drawRect(
      Rect.fromLTWH(cx + cw / 2 - 10, cy - ch + 6, 7, 6),
      windowPaint,
    );

    // 灯笼/门灯
    final lampPaint = Paint()
      ..color = const Color(0xFFD4A853).withOpacity(0.8 * glowPulse);
    canvas.drawCircle(Offset(cx, cy - ch - 2), 2.5, lampPaint);
  }

  /// 绘制行人剪影 + 长影子
  void _drawWalker(Canvas canvas, double w, double h) {
    // 行人在路的中间偏左位置
    final px = w * 0.38;
    final py = h * 0.72; // 脚底 y

    // ── 长影子（月光从右上方投射）──
    final shadowPath = Path();
    // 影子从脚底向左下方延伸
    shadowPath.moveTo(px - 2, py); // 左脚
    shadowPath.moveTo(px + 2, py); // 右脚
    shadowPath.moveTo(px, py - 28); // 头顶
    // 影子方向：左下（月光从右上）
    shadowPath.addPolygon([
      Offset(px - 2, py),
      Offset(px + 2, py),
      Offset(px + 2, py + 2),
      // 影子尖端
      Offset(px - 55, py + 50),
      Offset(px - 58, py + 48),
    ], true);

    final shadowPaint = Paint()
      ..color = const Color(0xFF0A1520).withOpacity(0.35);
    canvas.drawPath(shadowPath, shadowPaint);

    // 更自然的影子用梯形
    final shadow2 = Path();
    shadow2.moveTo(px - 3, py); // 左脚底
    shadow2.moveTo(px + 3, py); // 右脚底
    shadow2.lineTo(px - 60, py + 55); // 影子尖端
    shadow2.lineTo(px - 48, py + 55);
    shadow2.close();
    canvas.drawPath(shadow2, shadowPaint);

    // ── 行人剪影 ──
    final personPaint = Paint()..color = const Color(0xFF0E1A28);

    // 头
    canvas.drawCircle(Offset(px, py - 28), 5, personPaint);

    // 身体
    final bodyPath = Path();
    bodyPath.moveTo(px - 4, py - 23); // 左肩
    bodyPath.lineTo(px + 4, py - 23); // 右肩
    bodyPath.lineTo(px + 3, py - 8); // 右腰
    bodyPath.lineTo(px - 3, py - 8); // 左腰
    bodyPath.close();
    canvas.drawPath(bodyPath, personPaint);

    // 左腿（走路姿态：微微弯曲）
    final leftLegPath = Path();
    leftLegPath.moveTo(px - 2, py - 8);
    leftLegPath.lineTo(px - 5, py);
    leftLegPath.lineTo(px - 3, py);
    leftLegPath.lineTo(px, py - 8);
    leftLegPath.close();
    canvas.drawPath(leftLegPath, personPaint);

    // 右腿（微微前迈）
    final rightLegPath = Path();
    rightLegPath.moveTo(px + 1, py - 8);
    rightLegPath.lineTo(px + 5, py);
    rightLegPath.lineTo(px + 3, py);
    rightLegPath.lineTo(px - 1, py - 8);
    rightLegPath.close();
    canvas.drawPath(rightLegPath, personPaint);

    // 左臂（自然下垂，微微后摆）
    canvas.drawLine(
      Offset(px - 4, py - 22),
      Offset(px - 7, py - 13),
      Paint()
        ..color = const Color(0xFF0E1A28)
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round,
    );

    // 右臂（微微前摆）
    canvas.drawLine(
      Offset(px + 4, py - 22),
      Offset(px + 6, py - 14),
      Paint()
        ..color = const Color(0xFF0E1A28)
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _NightWalkPainter old) =>
      old.progress != progress;
}

// ─── 第三幕：咖啡馆内部 — 全屏沉浸式场景 ───

/// 咖啡馆内部全屏场景
/// 叠加层次：门框 + 风铃 → 墙壁/吧台 → 吊灯暖光 → 4 个角色 → 蒸汽/烛光
class _CafeIllustration extends StatefulWidget {
  const _CafeIllustration();

  @override
  State<_CafeIllustration> createState() => _CafeIllustrationState();
}

class _CafeIllustrationState extends State<_CafeIllustration>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 10000),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox.expand(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (_, __) => CustomPaint(
          size: Size.infinite,
          painter: _CafePainter(progress: _controller.value),
        ),
      ),
    ).animate().fadeIn(duration: 800.ms);
  }
}

/// 咖啡馆内部绘制器
///
/// 绘制层次（从后到前）：
/// 1. 墙壁 + 壁纸纹理 — 暖色调深褐
/// 2. 后墙装饰 — 置物架、画框
/// 3. 吧台 — 右侧长条吧台
/// 4. 咖啡师 — 吧台后，抬头看你
/// 5. 驻唱歌手 — 左后方小舞台，手指停顿
/// 6. 笔记本人 — 中间桌子，合上笔记本
/// 7. 发呆的人 — 角落，抬头
/// 8. 门框 + 风铃 — 左侧边缘
/// 9. 吊灯 + 暖光氛围 — 空中悬挂
/// 10. 咖啡蒸汽 + 烛光闪烁
class _CafePainter extends CustomPainter {
  final double progress;

  _CafePainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // ── 1. 墙壁 + 氛围底色 ──
    _drawWalls(canvas, w, h);

    // ── 2. 后墙装饰 ──
    _drawBackWallDecor(canvas, w, h);

    // ── 3. 吧台 ──
    _drawBar(canvas, w, h);

    // ── 4. 咖啡师（吧台后，抬头看你）──
    _drawBarista(canvas, w, h);

    // ── 5. 驻唱歌手（左后方小舞台）──
    _drawSinger(canvas, w, h);

    // ── 6. 笔记本人（中间桌子）──
    _drawLaptopPerson(canvas, w, h);

    // ── 7. 发呆的人（角落）──
    _drawDaydreamer(canvas, w, h);

    // ── 8. 门框 + 风铃 ──
    _drawDoorAndChime(canvas, w, h);

    // ── 9. 吊灯 + 暖光氛围 ──
    _drawPendantLights(canvas, w, h);

    // ── 10. 蒸汽 + 烛光 ──
    _drawAtmosphere(canvas, w, h);
  }

  /// 绘制墙壁 + 地板
  void _drawWalls(Canvas canvas, double w, double h) {
    // 后墙 — 深暖褐色
    final wallPaint = Paint()..color = const Color(0xFF2A2220);
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h * 0.65), wallPaint);

    // 墙壁微妙纹理线（横向）
    final texPaint = Paint()
      ..color = const Color(0xFF352C28).withOpacity(0.4)
      ..strokeWidth = 0.5;
    for (int i = 0; i < 12; i++) {
      final y = h * 0.05 + i * h * 0.05;
      canvas.drawLine(Offset(w * 0.08, y), Offset(w * 0.92, y), texPaint);
    }

    // 地板 — 更深的暖棕
    final floorPaint = Paint()..color = const Color(0xFF1E1816);
    canvas.drawRect(Rect.fromLTWH(0, h * 0.65, w, h * 0.35), floorPaint);

    // 地板纹理（透视木纹线）
    final floorLinePaint = Paint()
      ..color = const Color(0xFF282220).withOpacity(0.5)
      ..strokeWidth = 0.8;
    for (int i = 0; i < 6; i++) {
      final y = h * 0.65 + i * h * 0.05 + 5;
      canvas.drawLine(Offset(0, y), Offset(w, y), floorLinePaint);
    }

    // 墙脚线
    final baseboardPaint = Paint()..color = const Color(0xFF1A1512);
    canvas.drawRect(Rect.fromLTWH(0, h * 0.64, w, h * 0.015), baseboardPaint);
  }

  /// 后墙装饰
  void _drawBackWallDecor(Canvas canvas, double w, double h) {
    // ── 置物架（右侧吧台后方墙上）──
    final shelfPaint = Paint()..color = const Color(0xFF3A3230);
    // 两层架子
    canvas.drawRect(
      Rect.fromLTWH(w * 0.55, h * 0.20, w * 0.35, 3),
      shelfPaint,
    );
    canvas.drawRect(
      Rect.fromLTWH(w * 0.55, h * 0.35, w * 0.35, 3),
      shelfPaint,
    );

    // 架子上的瓶子/杯子（抽象小形状）
    final bottlePaint = Paint()..color = const Color(0xFF4A4240);
    // 上层架子
    canvas.drawRect(Rect.fromLTWH(w * 0.58, h * 0.13, 6, 7), bottlePaint);
    canvas.drawRect(Rect.fromLTWH(w * 0.64, h * 0.14, 5, 6), bottlePaint);
    canvas.drawRect(Rect.fromLTWH(w * 0.72, h * 0.12, 7, 8), bottlePaint);
    canvas.drawRect(Rect.fromLTWH(w * 0.80, h * 0.13, 5, 7), bottlePaint);
    // 下层架子
    canvas.drawRect(Rect.fromLTWH(w * 0.57, h * 0.28, 6, 7), bottlePaint);
    canvas.drawRect(Rect.fromLTWH(w * 0.66, h * 0.29, 5, 6), bottlePaint);
    canvas.drawRect(Rect.fromLTWH(w * 0.74, h * 0.27, 7, 8), bottlePaint);
    canvas.drawRect(Rect.fromLTWH(w * 0.83, h * 0.28, 5, 7), bottlePaint);

    // ── 画框（左侧墙上）──
    final framePaint = Paint()
      ..color = const Color(0xFF4A4038)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawRect(
      Rect.fromLTWH(w * 0.12, h * 0.12, w * 0.15, h * 0.18),
      framePaint,
    );
    // 画框内微弱暖光（暗示一幅暖色画）
    final frameContentPaint = Paint()
      ..color = const Color(0xFF3A302A).withOpacity(0.5);
    canvas.drawRect(
      Rect.fromLTWH(w * 0.12 + 2, h * 0.12 + 2, w * 0.15 - 4, h * 0.18 - 4),
      frameContentPaint,
    );
  }

  /// 绘制吧台
  void _drawBar(Canvas canvas, double w, double h) {
    // 吧台台面 — 右侧1/3区域
    final barTop = h * 0.50;
    final barPaint = Paint()..color = const Color(0xFF3A302A);
    canvas.drawRect(
      Rect.fromLTWH(w * 0.52, barTop, w * 0.46, h * 0.04),
      barPaint,
    );

    // 吧台前面板（稍深色）
    final barFrontPaint = Paint()..color = const Color(0xFF2E2822);
    canvas.drawRect(
      Rect.fromLTWH(w * 0.52, barTop + h * 0.04, w * 0.46, h * 0.12),
      barFrontPaint,
    );

    // 吧台上的咖啡机（抽象矩形）
    final machinePaint = Paint()..color = const Color(0xFF4A4240);
    canvas.drawRect(
      Rect.fromLTWH(w * 0.78, barTop - h * 0.06, w * 0.08, h * 0.06),
      machinePaint,
    );
    // 咖啡机顶部
    canvas.drawRect(
      Rect.fromLTWH(w * 0.79, barTop - h * 0.09, w * 0.06, h * 0.03),
      machinePaint,
    );

    // 吧台上的杯子
    final cupPaint = Paint()..color = const Color(0xFF5A5250);
    canvas.drawRect(
      Rect.fromLTWH(w * 0.62, barTop - 5, 6, 5),
      cupPaint,
    );
    canvas.drawRect(
      Rect.fromLTWH(w * 0.70, barTop - 5, 6, 5),
      cupPaint,
    );
  }

  /// 绘制咖啡师 — 吧台后，抬头看你
  void _drawBarista(Canvas canvas, double w, double h) {
    final bx = w * 0.68;
    final by = h * 0.48; // 脚底（吧台后面只能看到上半身）

    final personPaint = Paint()..color = const Color(0xFF1A1512);
    final accentPaint = Paint()..color = const Color(0xFFD4A853).withOpacity(0.4);

    // 头（微微抬起看你）
    canvas.drawCircle(Offset(bx, by - 42), 7, personPaint);

    // 围裙/上半身
    final bodyPath = Path();
    bodyPath.moveTo(bx - 8, by - 35);
    bodyPath.lineTo(bx + 8, by - 35);
    bodyPath.lineTo(bx + 10, by - 10);
    bodyPath.lineTo(bx - 10, by - 10);
    bodyPath.close();
    canvas.drawPath(bodyPath, personPaint);

    // 围裙带子（暖色标记 — 咖啡师的识别色）
    canvas.drawRect(
      Rect.fromLTWH(bx - 6, by - 25, 12, 2),
      accentPaint,
    );

    // 右手举着杯子（抬头看你的动态）
    canvas.drawLine(
      Offset(bx + 8, by - 30),
      Offset(bx + 16, by - 22),
      Paint()
        ..color = const Color(0xFF1A1512)
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round,
    );
    // 手中的杯子
    canvas.drawRect(
      Rect.fromLTWH(bx + 14, by - 26, 5, 5),
      Paint()..color = const Color(0xFF3A3230),
    );

    // 抬头看你的眼神微光（暗示注意到你）
    final lookGlow = Paint()
      ..color = const Color(0xFFD4A853).withOpacity(0.08)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    canvas.drawCircle(Offset(bx, by - 42), 14, lookGlow);
  }

  /// 绘制驻唱歌手 — 左后方小舞台，手指停顿
  void _drawSinger(Canvas canvas, double w, double h) {
    final sx = w * 0.22;
    final sy = h * 0.38; // 脚底（较高处，在舞台/高脚凳上）

    final personPaint = Paint()..color = const Color(0xFF1A1512);

    // 小舞台/高脚凳
    canvas.drawRect(
      Rect.fromLTWH(sx - 12, sy, 24, 3),
      Paint()..color = const Color(0xFF3A3230),
    );
    // 凳腿
    canvas.drawLine(
      Offset(sx - 8, sy + 3),
      Offset(sx - 10, sy + 18),
      Paint()..color = const Color(0xFF2A2420)..strokeWidth = 1.5,
    );
    canvas.drawLine(
      Offset(sx + 8, sy + 3),
      Offset(sx + 10, sy + 18),
      Paint()..color = const Color(0xFF2A2420)..strokeWidth = 1.5,
    );

    // 头（微微偏向吉他）
    canvas.drawCircle(Offset(sx, sy - 32), 6, personPaint);

    // 上半身
    final bodyPath = Path();
    bodyPath.moveTo(sx - 7, sy - 26);
    bodyPath.lineTo(sx + 7, sy - 26);
    bodyPath.lineTo(sx + 6, sy - 5);
    bodyPath.lineTo(sx - 6, sy - 5);
    bodyPath.close();
    canvas.drawPath(bodyPath, personPaint);

    // 吉他（抽象椭圆 + 颈）
    final guitarBodyPaint = Paint()..color = const Color(0xFF5A4A3A).withOpacity(0.7);
    canvas.drawOval(
      Rect.fromLTWH(sx + 4, sy - 20, 14, 18),
      guitarBodyPaint,
    );
    // 吉他颈
    canvas.drawLine(
      Offset(sx + 12, sy - 20),
      Offset(sx + 8, sy - 38),
      Paint()
        ..color = const Color(0xFF5A4A3A)
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round,
    );

    // 手指停顿的微弱光点（暗示刚才在弹，现在停了）
    final pausePulse = sin(progress * pi * 2 + 1.0) * 0.15 + 0.85;
    final pauseGlow = Paint()
      ..color = const Color(0xFFD4A853).withOpacity(0.1 * pausePulse)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
    canvas.drawCircle(Offset(sx + 11, sy - 14), 6, pauseGlow);

    // 音乐符（漂浮在旁边，正在消散）
    final noteAlpha = sin(progress * pi * 2 + 2.0) * 0.3 + 0.3;
    final notePaint = Paint()
      ..color = const Color(0xFFD4A853).withOpacity(noteAlpha * 0.3);
    // 小音符 ♪
    canvas.drawCircle(Offset(sx + 25, sy - 40), 2, notePaint);
    canvas.drawLine(
      Offset(sx + 27, sy - 40),
      Offset(sx + 27, sy - 48),
      Paint()
        ..color = const Color(0xFFD4A853).withOpacity(noteAlpha * 0.3)
        ..strokeWidth = 1,
    );
    // 第二个音符
    canvas.drawCircle(Offset(sx + 32, sy - 35), 1.5, notePaint);
    canvas.drawLine(
      Offset(sx + 33.5, sy - 35),
      Offset(sx + 33.5, sy - 42),
      Paint()
        ..color = const Color(0xFFD4A853).withOpacity(noteAlpha * 0.2)
        ..strokeWidth = 1,
    );
  }

  /// 绘制笔记本人 — 中间桌子，合上笔记本
  void _drawLaptopPerson(Canvas canvas, double w, double h) {
    final lx = w * 0.42;
    final ly = h * 0.58; // 桌面高度

    final personPaint = Paint()..color = const Color(0xFF1A1512);

    // 桌子
    canvas.drawRect(
      Rect.fromLTWH(lx - 22, ly, 44, 3),
      Paint()..color = const Color(0xFF3A3230),
    );
    // 桌腿
    canvas.drawLine(
      Offset(lx - 18, ly + 3),
      Offset(lx - 20, ly + 25),
      Paint()..color = const Color(0xFF2A2420)..strokeWidth = 2,
    );
    canvas.drawLine(
      Offset(lx + 18, ly + 3),
      Offset(lx + 20, ly + 25),
      Paint()..color = const Color(0xFF2A2420)..strokeWidth = 2,
    );

    // 椅子（背面可见）
    canvas.drawRect(
      Rect.fromLTWH(lx - 10, ly - 22, 20, 2),
      Paint()..color = const Color(0xFF2E2822),
    );
    canvas.drawLine(
      Offset(lx - 10, ly - 20),
      Offset(lx - 12, ly + 5),
      Paint()..color = const Color(0xFF2E2822)..strokeWidth = 2,
    );
    canvas.drawLine(
      Offset(lx + 10, ly - 20),
      Offset(lx + 12, ly + 5),
      Paint()..color = const Color(0xFF2E2822)..strokeWidth = 2,
    );

    // 头（低头，看桌面的样子 — 合上笔记本后微微抬头）
    canvas.drawCircle(Offset(lx, ly - 18), 5.5, personPaint);

    // 上半身
    final bodyPath = Path();
    bodyPath.moveTo(lx - 6, ly - 12);
    bodyPath.lineTo(lx + 6, ly - 12);
    bodyPath.lineTo(lx + 5, ly + 2);
    bodyPath.lineTo(lx - 5, ly + 2);
    bodyPath.close();
    canvas.drawPath(bodyPath, personPaint);

    // 合上的笔记本（在桌面上 — 倒V形盖着）
    final laptopPaint = Paint()..color = const Color(0xFF3A4A5E).withOpacity(0.7);
    final laptopPath = Path();
    laptopPath.moveTo(lx - 8, ly - 1);
    laptopPath.lineTo(lx, ly - 5);
    laptopPath.lineTo(lx + 8, ly - 1);
    laptopPath.lineTo(lx + 8, ly);
    laptopPath.lineTo(lx - 8, ly);
    laptopPath.close();
    canvas.drawPath(laptopPath, laptopPaint);

    // 双手放在桌上（合上笔记本的姿态）
    canvas.drawLine(
      Offset(lx - 6, ly - 8),
      Offset(lx - 10, ly - 2),
      Paint()
        ..color = const Color(0xFF1A1512)
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawLine(
      Offset(lx + 6, ly - 8),
      Offset(lx + 10, ly - 2),
      Paint()
        ..color = const Color(0xFF1A1512)
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round,
    );
  }

  /// 绘制发呆的人 — 角落，抬头
  void _drawDaydreamer(Canvas canvas, double w, double h) {
    final dx = w * 0.15;
    final dy = h * 0.55;

    final personPaint = Paint()..color = const Color(0xFF1A1512);

    // 角落的小桌子
    canvas.drawRect(
      Rect.fromLTWH(dx - 14, dy, 28, 2.5),
      Paint()..color = const Color(0xFF3A3230),
    );
    canvas.drawLine(
      Offset(dx - 12, dy + 2.5),
      Offset(dx - 14, dy + 20),
      Paint()..color = const Color(0xFF2A2420)..strokeWidth = 1.5,
    );
    canvas.drawLine(
      Offset(dx + 12, dy + 2.5),
      Offset(dx + 14, dy + 20),
      Paint()..color = const Color(0xFF2A2420)..strokeWidth = 1.5,
    );

    // 头（微微抬起 — 发呆后抬头看你）
    canvas.drawCircle(Offset(dx, dy - 20), 5.5, personPaint);

    // 上半身（微微后靠）
    final bodyPath = Path();
    bodyPath.moveTo(dx - 6, dy - 14);
    bodyPath.lineTo(dx + 6, dy - 14);
    bodyPath.lineTo(dx + 7, dy + 2);
    bodyPath.lineTo(dx - 7, dy + 2);
    bodyPath.close();
    canvas.drawPath(bodyPath, personPaint);

    // 桌上的咖啡杯（冒着蒸汽，在 _drawAtmosphere 中画蒸汽）
    canvas.drawRect(
      Rect.fromLTWH(dx - 4, dy - 5, 7, 5),
      Paint()..color = const Color(0xFF4A4240),
    );
    // 杯把
    canvas.drawArc(
      Rect.fromLTWH(dx + 3, dy - 4, 4, 3),
      -pi / 2,
      pi,
      false,
      Paint()
        ..color = const Color(0xFF4A4240)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );

    // 抬头看的微弱眼神光
    final lookGlow = Paint()
      ..color = const Color(0xFFD4A853).withOpacity(0.06)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
    canvas.drawCircle(Offset(dx, dy - 20), 10, lookGlow);
  }

  /// 绘制门框 + 风铃
  void _drawDoorAndChime(Canvas canvas, double w, double h) {
    final doorPaint = Paint()..color = const Color(0xFF1E1816);

    // 门框 — 左侧边缘
    // 左门框
    canvas.drawRect(
      Rect.fromLTWH(0, h * 0.08, w * 0.05, h * 0.57),
      doorPaint,
    );
    // 右门框
    canvas.drawRect(
      Rect.fromLTWH(w * 0.16, h * 0.08, w * 0.02, h * 0.57),
      doorPaint,
    );
    // 门楣
    canvas.drawRect(
      Rect.fromLTWH(0, h * 0.06, w * 0.18, h * 0.025),
      doorPaint,
    );

    // 门外的夜色（门缝间的深蓝色）
    canvas.drawRect(
      Rect.fromLTWH(w * 0.05, h * 0.085, w * 0.11, h * 0.56),
      Paint()..color = const Color(0xFF0E1A28),
    );

    // ── 风铃 ──
    final chimeCenterX = w * 0.10;
    final chimeTopY = h * 0.085;

    // 风铃悬挂线
    canvas.drawLine(
      Offset(chimeCenterX, chimeTopY),
      Offset(chimeCenterX, chimeTopY + 12),
      Paint()
        ..color = const Color(0xFF6A5A4A)
        ..strokeWidth = 0.8,
    );

    // 风铃主体（小三角/菱形）
    final chimeSwing = sin(progress * pi * 4) * 3; // 风铃摇曳
    final chimePaint = Paint()..color = const Color(0xFF8A7A6A).withOpacity(0.7);
    final chimePath = Path();
    chimePath.moveTo(chimeCenterX + chimeSwing, chimeTopY + 12);
    chimePath.lineTo(chimeCenterX - 4 + chimeSwing, chimeTopY + 22);
    chimePath.lineTo(chimeCenterX + 4 + chimeSwing, chimeTopY + 22);
    chimePath.close();
    canvas.drawPath(chimePath, chimePaint);

    // 风铃下方的小片
    final pieceSwing = sin(progress * pi * 4 + 0.5) * 4;
    canvas.drawLine(
      Offset(chimeCenterX + chimeSwing, chimeTopY + 22),
      Offset(chimeCenterX + pieceSwing, chimeTopY + 30),
      Paint()
        ..color = const Color(0xFF8A7A6A).withOpacity(0.5)
        ..strokeWidth = 1,
    );
    canvas.drawCircle(
      Offset(chimeCenterX + pieceSwing, chimeTopY + 31),
      1.5,
      chimePaint,
    );

    // 风铃碰撞微光
    final chimeSpark = sin(progress * pi * 4) * 0.5 + 0.5;
    final sparkPaint = Paint()
      ..color = const Color(0xFFD4A853).withOpacity(0.1 * chimeSpark)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
    canvas.drawCircle(
      Offset(chimeCenterX + chimeSwing, chimeTopY + 18),
      8,
      sparkPaint,
    );
  }

  /// 绘制吊灯 + 暖光氛围
  void _drawPendantLights(Canvas canvas, double w, double h) {
    // 三盏吊灯
    final lights = [
      [0.25, 0.06], // 左
      [0.50, 0.04], // 中
      [0.75, 0.06], // 右
    ];

    for (int i = 0; i < lights.length; i++) {
      final lx = lights[i][0] * w;
      final ly = lights[i][1] * h;

      // 灯线
      canvas.drawLine(
        Offset(lx, 0),
        Offset(lx, ly + 8),
        Paint()
          ..color = const Color(0xFF4A4240)
          ..strokeWidth = 1,
      );

      // 灯罩（倒梯形）
      final shadePath = Path();
      shadePath.moveTo(lx - 8, ly + 8);
      shadePath.lineTo(lx + 8, ly + 8);
      shadePath.lineTo(lx + 12, ly + 16);
      shadePath.lineTo(lx - 12, ly + 16);
      shadePath.close();
      canvas.drawPath(
        shadePath,
        Paint()..color = const Color(0xFF3A3230),
      );

      // 灯泡（暖金色）
      final bulbPulse = sin(progress * pi * 2 + i * 2.1) * 0.08 + 0.92;
      final bulbPaint = Paint()
        ..color = const Color(0xFFD4A853).withOpacity(0.8 * bulbPulse);
      canvas.drawCircle(Offset(lx, ly + 18), 3, bulbPaint);

      // 暖光下射（大范围柔光锥）
      final conePaint = Paint()
        ..color = const Color(0xFFD4A853).withOpacity(0.04 * bulbPulse)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 30);
      final conePath = Path();
      conePath.moveTo(lx - 12, ly + 16);
      conePath.lineTo(lx + 12, ly + 16);
      conePath.lineTo(lx + 60, h * 0.65);
      conePath.lineTo(lx - 60, h * 0.65);
      conePath.close();
      canvas.drawPath(conePath, conePaint);

      // 灯泡周围小光晕
      final haloPaint = Paint()
        ..color = const Color(0xFFD4A853).withOpacity(0.12 * bulbPulse)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);
      canvas.drawCircle(Offset(lx, ly + 18), 15, haloPaint);
    }
  }

  /// 绘制蒸汽 + 烛光等氛围元素
  void _drawAtmosphere(Canvas canvas, double w, double h) {
    // ── 咖啡蒸汽（发呆的人桌上的杯子）──
    final steamX = w * 0.15;
    final steamY = h * 0.55 - 5;

    for (int i = 0; i < 3; i++) {
      final steamPhase = progress * pi * 2 + i * 2.0;
      final steamOffset = sin(steamPhase) * 3;
      final steamAlpha = (sin(steamPhase + pi / 2) * 0.5 + 0.5) * 0.15;
      final steamRise = i * 8.0 + sin(steamPhase) * 2;

      canvas.drawLine(
        Offset(steamX + steamOffset - 1, steamY - steamRise),
        Offset(steamX + steamOffset + 1, steamY - steamRise - 6),
        Paint()
          ..color = Colors.white.withOpacity(steamAlpha)
          ..strokeWidth = 1.5
          ..strokeCap = StrokeCap.round,
      );
    }

    // ── 吧台上的咖啡蒸汽 ──
    final barSteamX = w * 0.62;
    final barSteamY = h * 0.50 - 5;

    for (int i = 0; i < 2; i++) {
      final steamPhase = progress * pi * 2 + i * 1.5 + 1.0;
      final steamOffset = sin(steamPhase) * 2;
      final steamAlpha = (sin(steamPhase + pi / 2) * 0.5 + 0.5) * 0.12;
      final steamRise = i * 7.0 + sin(steamPhase) * 2;

      canvas.drawLine(
        Offset(barSteamX + steamOffset - 1, barSteamY - steamRise),
        Offset(barSteamX + steamOffset + 1, barSteamY - steamRise - 5),
        Paint()
          ..color = Colors.white.withOpacity(steamAlpha)
          ..strokeWidth = 1.2
          ..strokeCap = StrokeCap.round,
      );
    }

    // ── 烛光（吧台上的小烛台）──
    final candleX = w * 0.88;
    final candleY = h * 0.50;

    // 烛台
    canvas.drawRect(
      Rect.fromLTWH(candleX - 2, candleY - 6, 4, 6),
      Paint()..color = const Color(0xFF4A4240),
    );

    // 火焰（动态跳动）
    final flameFlicker = sin(progress * pi * 6) * 1.5;
    final flameAlpha = sin(progress * pi * 6 + 0.5) * 0.1 + 0.7;
    final flamePath = Path();
    flamePath.moveTo(candleX - 2, candleY - 6);
    flamePath.quadraticBezierTo(
      candleX + flameFlicker, candleY - 16,
      candleX, candleY - 18,
    );
    flamePath.quadraticBezierTo(
      candleX - flameFlicker, candleY - 16,
      candleX + 2, candleY - 6,
    );
    flamePath.close();
    canvas.drawPath(
      flamePath,
      Paint()..color = const Color(0xFFD4A853).withOpacity(flameAlpha * 0.7),
    );

    // 烛光晕
    final candleGlow = Paint()
      ..color = const Color(0xFFD4A853).withOpacity(0.06 * flameAlpha)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12);
    canvas.drawCircle(Offset(candleX, candleY - 10), 18, candleGlow);

    // ── 整体暖色氛围叠加（让画面更温暖）──
    final warmOverlay = Paint()
      ..color = const Color(0xFFD4A853).withOpacity(0.02)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 40);
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h * 0.65),
      warmOverlay,
    );
  }

  @override
  bool shouldRepaint(covariant _CafePainter old) =>
      old.progress != progress;
}

// ─── 第四幕：Logo + Slogan — 品牌 reveals 全屏场景 ───

/// Logo 场景全屏插画
/// 叠加层次：深色夜空 → 星点 → 满月图片（moon-overlap.png）→ 月亮光晕 → 地面光带
///
/// 设计理念：
/// 第三幕你被4个人看见，第四幕你被月亮看见。
/// 月亮是"月下"的灵魂——它一直都在，不需要推门，不需要风铃。
/// 从故事回到品牌，从热闹回到宁静，从具象回到意象。
/// 情绪：释然 + 期待
class _LogoIllustration extends StatefulWidget {
  const _LogoIllustration();

  @override
  State<_LogoIllustration> createState() => _LogoIllustrationState();
}

class _LogoIllustrationState extends State<_LogoIllustration>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 8000),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox.expand(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (_, __) => Stack(
          fit: StackFit.expand,
          children: [
            // 底层：CustomPaint（星空 + 光晕 + 地面光带）
            CustomPaint(
              size: Size.infinite,
              painter: _LogoScenePainter(progress: _controller.value),
            ),

            // 中层：满月图片（与光晕位置对齐，降亮度 + 边缘渐隐融入背景）
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              bottom: 0,
              child: Align(
                alignment: const Alignment(0, -0.36), // 居中于 h * 0.32，与光晕重合
                child: FractionallySizedBox(
                  widthFactor: 0.48,
                  child: AspectRatio(
                    aspectRatio: 1.0,
                    child: ShaderMask(
                      // 径向渐隐：中心全不透明 → 边缘渐隐至透明
                      shaderCallback: (bounds) => RadialGradient(
                        center: Alignment.center,
                        radius: 0.5,
                        colors: [
                          Colors.white,
                          Colors.white.withOpacity(0.85),
                          Colors.white.withOpacity(0.0),
                        ],
                        stops: const [0.0, 0.72, 1.0],
                      ).createShader(bounds),
                      blendMode: BlendMode.dstIn,
                      child: ColorFiltered(
                        // 降亮度：modulate 模式将像素色乘以滤镜色
                        colorFilter: ColorFilter.mode(
                          const Color(0xFFC0B8A8), // 约 75% 亮度，带微暖调
                          BlendMode.modulate,
                        ),
                        child: Image.asset(
                          'assets/images/moon-overlap.png',
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  ),
                ),
              ).animate().fadeIn(duration: 1400.ms, delay: 300.ms).scale(
                    begin: const Offset(0.85, 0.85),
                    end: const Offset(1.0, 1.0),
                    duration: 1000.ms,
                    curve: Curves.easeOutCubic,
                    delay: 300.ms,
                  ),
            ),
          ],
        ),
      ),
    ).animate().fadeIn(duration: 800.ms);
  }
}
/// Logo 场景绘制器
///
/// 绘制层次（从后到前）：
/// 1. 深色夜空背景（渐变，非纯色）
/// 2. 散落的星点（比第二幕更密更亮——因为此刻你不再孤独）
/// 3. 月亮光晕（多层柔光，衬托 moon-overlap.png）
/// 4. 底部微弱光带（月光洒在地面的意象——你被照亮了）
class _LogoScenePainter extends CustomPainter {
  final double progress;

  _LogoScenePainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // ── 1. 深色夜空背景（微妙渐变）──
    _drawSkyGradient(canvas, w, h);

    // ── 2. 散落的星点 ──
    _drawStars(canvas, w, h);

    // ── 3. 月亮光晕 ──
    _drawMoonGlow(canvas, w, h);

    // ── 4. 底部月光洒地 ──
    _drawGroundGlow(canvas, w, h);
  }

  /// 绘制夜空渐变（从顶部深黑到中部深蓝，暗示苍穹）
  void _drawSkyGradient(Canvas canvas, double w, double h) {
    final skyPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: const [
          Color(0xFF050810), // 顶部 — 极深黑蓝
          Color(0xFF0A0F1A), // 中部 — 月下品牌色
          Color(0xFF0E1422), // 底部 — 稍亮，暗示地面
        ],
        stops: const [0.0, 0.5, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), skyPaint);
  }

  /// 绘制散落的星点（比第二幕多且亮 — 此刻的星空为"你"而亮）
  void _drawStars(Canvas canvas, double w, double h) {
    final stars = [
      // 上半区（月亮周围，稀疏）
      [0.08, 0.04], [0.22, 0.08], [0.35, 0.05], [0.50, 0.14],
      [0.65, 0.03], [0.78, 0.09], [0.90, 0.06], [0.15, 0.18],
      [0.42, 0.16], [0.58, 0.15], [0.73, 0.20], [0.88, 0.13],
      // 中区（稍密）
      [0.05, 0.28], [0.18, 0.32], [0.30, 0.25], [0.45, 0.30],
      [0.62, 0.28], [0.75, 0.34], [0.82, 0.25], [0.95, 0.20],
      [0.12, 0.38], [0.28, 0.36], [0.38, 0.40], [0.52, 0.35],
      [0.68, 0.38], [0.85, 0.32], [0.92, 0.28], [0.08, 0.42],
      // 下半区（月亮下方，最密——你的来路被星光铺满）
      [0.05, 0.50], [0.15, 0.55], [0.25, 0.48], [0.35, 0.53],
      [0.48, 0.50], [0.58, 0.55], [0.65, 0.48], [0.78, 0.52],
      [0.88, 0.48], [0.95, 0.55], [0.10, 0.60], [0.22, 0.58],
      [0.40, 0.62], [0.55, 0.58], [0.70, 0.60], [0.85, 0.56],
      [0.32, 0.65], [0.62, 0.64], [0.92, 0.62],
    ];

    for (int i = 0; i < stars.length; i++) {
      final x = stars[i][0] * w;
      final y = stars[i][1] * h;

      // 星星闪烁 — 比第二幕更明亮，因为此刻你不孤独
      final twinkle = sin(progress * pi * 2 + i * 1.3) * 0.25 + 0.75;
      final brightness = (i % 5 == 0)
          ? 0.7 // 每5颗一颗亮星
          : (i % 3 == 0)
              ? 0.5
              : 0.3;
      final radius = (i % 5 == 0) ? 1.5 : (i % 3 == 0) ? 1.0 : 0.7;

      final starPaint = Paint()
        ..color = Colors.white.withOpacity(brightness * twinkle);
      canvas.drawCircle(Offset(x, y), radius, starPaint);

      // 亮星加微弱光晕
      if (i % 5 == 0) {
        final haloPaint = Paint()
          ..color = Colors.white.withOpacity(0.06 * twinkle)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
        canvas.drawCircle(Offset(x, y), 4, haloPaint);
      }
    }
  }

  /// 绘制月亮光晕（衬托 moon-overlap.png，形成"月亮照亮一切"的意象）
  void _drawMoonGlow(Canvas canvas, double w, double h) {
    final moonCx = w * 0.5;
    final moonCy = h * 0.32; // 月亮在屏幕上1/3处
    final glowPulse = sin(progress * pi * 2) * 0.04 + 0.96;

    // 极外层 — 品牌色极淡弥漫（月下的"场"）
    final outerGlow = Paint()
      ..color = const Color(0xFFD4A853).withOpacity(0.025 * glowPulse)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 100);
    canvas.drawCircle(Offset(moonCx, moonCy), w * 0.5, outerGlow);

    // 外层 — 月光弥散
    final farGlow = Paint()
      ..color = const Color(0xFFD4A853).withOpacity(0.04 * glowPulse)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 60);
    canvas.drawCircle(Offset(moonCx, moonCy), 250, farGlow);

    // 中层 — 柔和光晕
    final midGlow = Paint()
      ..color = const Color(0xFFD4A853).withOpacity(0.07 * glowPulse)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 30);
    canvas.drawCircle(Offset(moonCx, moonCy), 130, midGlow);

    // 内层 — 紧贴月亮
    final innerGlow = Paint()
      ..color = const Color(0xFFD4A853).withOpacity(0.12 * glowPulse)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12);
    canvas.drawCircle(Offset(moonCx, moonCy), 75, innerGlow);
  }

  /// 绘制底部月光洒地（你被照亮了 — 从咖啡馆到月光下的过渡）
  void _drawGroundGlow(Canvas canvas, double w, double h) {
    // 月光在地面形成椭圆形光斑
    final groundGlow = Paint()
      ..color = const Color(0xFFD4A853).withOpacity(0.025)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 40);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.5, h * 0.88),
        width: w * 0.8,
        height: h * 0.15,
      ),
      groundGlow,
    );

    // 极微弱的底部渐变条（暗示大地）
    final groundBar = Paint()
      ..color = const Color(0xFFD4A853).withOpacity(0.012)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 20);
    canvas.drawRect(
      Rect.fromLTWH(0, h * 0.82, w, h * 0.18),
      groundBar,
    );
  }

  @override
  bool shouldRepaint(covariant _LogoScenePainter old) =>
      old.progress != progress;
}
