import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../theme/spacing.dart';
import '../theme/typography.dart';

/// 月下 · 登录页
/// 微信一键登录
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage>
    with SingleTickerProviderStateMixin {
  bool _isLoading = false;
  late final AnimationController _sceneController;

  @override
  void initState() {
    super.initState();
    _sceneController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 10000),
    )..repeat();
  }

  @override
  void dispose() {
    _sceneController.dispose();
    super.dispose();
  }

  /// 微信登录
  /// 检测运行环境：非微信环境（如 iOS 模拟器）走 devLogin，
  /// 微信环境走 wechatLogin
  Future<void> _handleWechatLogin() async {
    setState(() => _isLoading = true);
    try {
      final authProvider = context.read<AuthProvider>();

      // 检测是否在微信环境中运行
      // iOS 模拟器 / 非微信 App 内无法调用微信 SDK，走 devLogin
      final isWechatEnv = Platform.environment.containsKey('IS_WECHAT_ENV') ||
          const bool.fromEnvironment('IS_WECHAT_ENV', defaultValue: false);

      if (!isWechatEnv) {
        // 非微信环境：开发模式登录（后端会跳过微信验证，签发 ID=1 测试用户 JWT）
        await authProvider.devLogin();
      } else {
        // 微信环境：调用微信 SDK 获取真实 code
        // TODO: 集成微信 SDK 获取 code：final code = await WechatSDK.login();
        final code = 'mock_wechat_code_${DateTime.now().millisecondsSinceEpoch}';
        await authProvider.wechatLogin(code);
      }

      if (!mounted) return;
      if (authProvider.state.isAuthenticated) {
        context.go('/home'); // 登录成功 → 进首页
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('登录失败：${authProvider.state.errorMessage ?? "未知错误"}')),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('登录失败：$e')),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        color: const Color(0xFF0A0F1A),
        child: SafeArea(
          child: Stack(
            fit: StackFit.expand,
            children: [
              // ── 全屏场景画 ──
              AnimatedBuilder(
                animation: _sceneController,
                builder: (_, __) => CustomPaint(
                  size: Size.infinite,
                  painter: _LoginScenePainter(
                    progress: _sceneController.value,
                  ),
                ),
              ),

              // ── 月亮图片 ──
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                bottom: 0,
                child: Align(
                  alignment: const Alignment(0, -0.55),
                  child: FractionallySizedBox(
                    widthFactor: 0.38,
                    child: AspectRatio(
                      aspectRatio: 1.0,
                      child: ShaderMask(
                        shaderCallback: (bounds) => RadialGradient(
                          center: Alignment.center,
                          radius: 0.5,
                          colors: [
                            Colors.white,
                            Colors.white.withOpacity(0.85),
                            Colors.white.withOpacity(0.0),
                          ],
                          stops: const [0.0, 0.70, 1.0],
                        ).createShader(bounds),
                        blendMode: BlendMode.dstIn,
                        child: ColorFiltered(
                          colorFilter: ColorFilter.mode(
                            const Color(0xFFC8C0B0),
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
                ).animate().fadeIn(duration: 1200.ms, delay: 200.ms).scale(
                      begin: const Offset(0.88, 0.88),
                      end: const Offset(1.0, 1.0),
                      duration: 800.ms,
                      curve: Curves.easeOutCubic,
                      delay: 200.ms,
                    ),
              ),

              // ── 文字 + 按钮区 ──
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Column(
                  children: [
                    // 品牌名
                    Text(
                      '月下',
                      style: YueTypography.h1.copyWith(
                        color: Colors.white.withOpacity(0.95),
                        fontSize: 34,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 6,
                      ),
                      textAlign: TextAlign.center,
                    ).animate().fadeIn(duration: 800.ms, delay: 400.ms).moveY(
                          begin: 12,
                          end: 0,
                          duration: 600.ms,
                          delay: 400.ms,
                        ),

                    const SizedBox(height: 10),

                    const SizedBox(height: 6),

                    // Slogan
                    Text(
                      '月下有酒，陪你天涯一味',
                      style: YueTypography.caption.copyWith(
                        color: Colors.white.withOpacity(0.50),
                        fontSize: 14,
                        letterSpacing: 1.5,
                      ),
                      textAlign: TextAlign.center,
                    ).animate().fadeIn(duration: 600.ms, delay: 700.ms),

                    const SizedBox(height: 40),

                    // 微信登录按钮
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: YueSpacing.xxl),
                      child: SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _handleWechatLogin,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF07C160),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(YueRadius.full),
                            ),
                            elevation: 0,
                          ),
                          child: _isLoading
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    // 微信图标（简化 SVG path）
                                    CustomPaint(
                                      size: const Size(22, 22),
                                      painter: _WechatIconPainter(
                                        color: Colors.white,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    const Text(
                                      '微信一键登录',
                                      style: TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                      ),
                    ).animate().fadeIn(duration: 600.ms, delay: 900.ms).moveY(
                          begin: 20,
                          end: 0,
                          duration: 600.ms,
                          delay: 900.ms,
                        ),

                    const SizedBox(height: YueSpacing.lg),

                    // 协议
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: YueSpacing.xxl),
                      child: Text(
                        '登录即同意《用户协议》和《隐私政策》',
                        style: YueTypography.small.copyWith(
                          color: Colors.white.withOpacity(0.35),
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ).animate().fadeIn(duration: 400.ms, delay: 1100.ms),

                    // iOS Home Indicator 安全间距
                    const SizedBox(height: 56),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── 登录页全屏场景绘制器 ───

/// 登录页场景画
///
/// 绘制层次（从后到前）：
/// 1. 深色夜空渐变
/// 2. 星点（闪烁）
/// 3. 月亮光晕（衬托 moon-overlap.png）
/// 4. 人物飞舞剪影（月下）
/// 5. 底部花朵装饰
class _LoginScenePainter extends CustomPainter {
  final double progress;

  _LoginScenePainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // ── 1. 夜空渐变 ──
    _drawSky(canvas, w, h);

    // ── 2. 星点 ──
    _drawStars(canvas, w, h);

    // ── 3. 月亮光晕 ──
    _drawMoonGlow(canvas, w, h);

    // ── 4. 飞舞人物剪影 ──
    _drawFlyingFigure(canvas, w, h);

    // ── 5. 花朵装饰 ──
    _drawFlowers(canvas, w, h);
  }

  void _drawSky(Canvas canvas, double w, double h) {
    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: const [
          Color(0xFF050810),
          Color(0xFF0A0F1A),
          Color(0xFF0E1422),
          Color(0xFF121828),
        ],
        stops: const [0.0, 0.35, 0.7, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), paint);
  }

  void _drawStars(Canvas canvas, double w, double h) {
    final stars = [
      [0.05, 0.03], [0.15, 0.08], [0.28, 0.05], [0.42, 0.10],
      [0.55, 0.04], [0.68, 0.12], [0.80, 0.06], [0.92, 0.09],
      [0.08, 0.18], [0.22, 0.22], [0.38, 0.16], [0.52, 0.20],
      [0.65, 0.15], [0.78, 0.22], [0.88, 0.18], [0.12, 0.30],
      [0.30, 0.28], [0.48, 0.32], [0.62, 0.26], [0.75, 0.30],
      [0.90, 0.24], [0.03, 0.38], [0.18, 0.40], [0.35, 0.36],
      [0.50, 0.38], [0.70, 0.35], [0.85, 0.40], [0.95, 0.32],
    ];

    for (int i = 0; i < stars.length; i++) {
      final x = stars[i][0] * w;
      final y = stars[i][1] * h;
      final twinkle = sin(progress * pi * 2 + i * 1.7) * 0.3 + 0.7;
      final isBright = i % 4 == 0;
      final radius = isBright ? 1.3 : 0.7;
      final brightness = isBright ? 0.6 : 0.25;

      final paint = Paint()
        ..color = Colors.white.withOpacity(brightness * twinkle);
      canvas.drawCircle(Offset(x, y), radius, paint);

      if (isBright) {
        final haloPaint = Paint()
          ..color = Colors.white.withOpacity(0.05 * twinkle)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
        canvas.drawCircle(Offset(x, y), 4, haloPaint);
      }
    }
  }

  void _drawMoonGlow(Canvas canvas, double w, double h) {
    final moonCx = w * 0.5;
    final moonCy = h * 0.22;
    final glowPulse = sin(progress * pi * 2) * 0.04 + 0.96;

    // 极外层
    final outerGlow = Paint()
      ..color = const Color(0xFFD4A853).withOpacity(0.02 * glowPulse)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 80);
    canvas.drawCircle(Offset(moonCx, moonCy), w * 0.45, outerGlow);

    // 外层
    final farGlow = Paint()
      ..color = const Color(0xFFD4A853).withOpacity(0.04 * glowPulse)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 50);
    canvas.drawCircle(Offset(moonCx, moonCy), 200, farGlow);

    // 中层
    final midGlow = Paint()
      ..color = const Color(0xFFD4A853).withOpacity(0.06 * glowPulse)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 25);
    canvas.drawCircle(Offset(moonCx, moonCy), 110, midGlow);

    // 内层
    final innerGlow = Paint()
      ..color = const Color(0xFFD4A853).withOpacity(0.10 * glowPulse)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);
    canvas.drawCircle(Offset(moonCx, moonCy), 65, innerGlow);
  }

  /// 飞舞/跳跃人物剪影
  /// 在月亮下方，一个舒展身体的剪影，像在月下飞舞
  void _drawFlyingFigure(Canvas canvas, double w, double h) {
    final cx = w * 0.5;
    final cy = h * 0.40; // 月亮正下方

    // 微弱的浮动动画
    final float = sin(progress * pi * 2) * 3.0;
    final cy2 = cy + float;

    final personPaint = Paint()..color = const Color(0xFF0A0F1A);

    // 头
    canvas.drawCircle(Offset(cx, cy2 - 18), 5, personPaint);

    // 身体 — 微微后仰，舒展姿态
    final bodyPath = Path();
    bodyPath.moveTo(cx - 4, cy2 - 13);
    bodyPath.lineTo(cx + 4, cy2 - 13);
    bodyPath.lineTo(cx + 3, cy2 + 2);
    bodyPath.lineTo(cx - 3, cy2 + 2);
    bodyPath.close();
    canvas.drawPath(bodyPath, personPaint);

    // 左臂 — 向上伸展（飞舞感）
    final leftArmAngle = sin(progress * pi * 2 + 0.5) * 0.15 - 0.8;
    canvas.drawLine(
      Offset(cx - 4, cy2 - 12),
      Offset(cx - 4 + cos(leftArmAngle) * 16,
          cy2 - 12 + sin(leftArmAngle) * 16),
      Paint()
        ..color = const Color(0xFF0A0F1A)
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round,
    );

    // 右臂 — 向侧上方伸展
    final rightArmAngle = sin(progress * pi * 2 + 1.0) * 0.15 - 1.0;
    canvas.drawLine(
      Offset(cx + 4, cy2 - 12),
      Offset(cx + 4 + cos(-rightArmAngle) * 16,
          cy2 - 12 + sin(-rightArmAngle) * 16),
      Paint()
        ..color = const Color(0xFF0A0F1A)
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round,
    );

    // 左腿 — 微微弯曲向下
    canvas.drawLine(
      Offset(cx - 2, cy2 + 2),
      Offset(cx - 7, cy2 + 16),
      Paint()
        ..color = const Color(0xFF0A0F1A)
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round,
    );

    // 右腿 — 向后飘
    canvas.drawLine(
      Offset(cx + 2, cy2 + 2),
      Offset(cx + 8, cy2 + 14),
      Paint()
        ..color = const Color(0xFF0A0F1A)
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round,
    );

    // 人物周围的微弱光晕（月亮照亮的感觉）
    final figGlow = Paint()
      ..color = const Color(0xFFD4A853).withOpacity(0.04)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 15);
    canvas.drawCircle(Offset(cx, cy2 - 5), 25, figGlow);
  }

  /// 底部花朵装饰 — 稀疏的花草，与人物剪影呼应
  void _drawFlowers(Canvas canvas, double w, double h) {
    final flowers = [
      // [x%, y%, size, petalCount]
      [0.15, 0.56, 1.0, 5],
      [0.25, 0.60, 0.7, 4],
      [0.72, 0.55, 0.9, 5],
      [0.82, 0.59, 0.6, 4],
      [0.40, 0.58, 0.5, 3],
      [0.60, 0.57, 0.4, 3],
      [0.10, 0.62, 0.5, 4],
      [0.90, 0.61, 0.4, 3],
    ];

    for (int i = 0; i < flowers.length; i++) {
      final fx = flowers[i][0] * w;
      final fy = flowers[i][1] * h;
      final fSize = flowers[i][2] as double;
      final petalCount = flowers[i][3] as int;

      // 呼吸动画
      final breath = sin(progress * pi * 2 + i * 2.3) * 0.15 + 0.85;
      final alpha = 0.5 * breath * fSize;

      // 茎
      final stemPaint = Paint()
        ..color = const Color(0xFF3A5A4A).withOpacity(0.4 * alpha)
        ..strokeWidth = 1;
      canvas.drawLine(
        Offset(fx, fy),
        Offset(fx + sin(i * 1.2) * 3, fy + 14 * fSize),
        stemPaint,
      );

      // 叶子（小弧线）
      if (fSize > 0.6) {
        canvas.drawArc(
          Rect.fromLTWH(fx - 3, fy + 5 * fSize, 6, 4),
          0,
          pi,
          false,
          Paint()
            ..color = const Color(0xFF3A5A4A).withOpacity(0.3 * alpha)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.8,
        );
      }

      // 花瓣
      final petalPaint = Paint()
        ..color = const Color(0xFFD4A853).withOpacity(0.35 * alpha);
      for (int p = 0; p < petalCount; p++) {
        final angle = p * pi * 2 / petalCount - pi / 2;
        final px = fx + cos(angle) * 3.5 * fSize;
        final py = fy + sin(angle) * 3.5 * fSize;
        canvas.drawCircle(Offset(px, py), 2.0 * fSize, petalPaint);
      }

      // 花心
      final centerPaint = Paint()
        ..color = const Color(0xFFD4A853).withOpacity(0.55 * alpha);
      canvas.drawCircle(Offset(fx, fy), 1.5 * fSize, centerPaint);

      // 微弱发光
      final glowPaint = Paint()
        ..color = const Color(0xFFD4A853).withOpacity(0.06 * alpha)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
      canvas.drawCircle(Offset(fx, fy), 7 * fSize, glowPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _LoginScenePainter old) =>
      old.progress != progress;
}

// ─── 微信图标绘制器（简化版） ───

class _WechatIconPainter extends CustomPainter {
  final Color color;

  _WechatIconPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final s = size.width / 22; // 缩放因子

    // 外层气泡（大）
    final outerPath = Path();
    outerPath.moveTo(6 * s, 4 * s);
    outerPath.cubicTo(2 * s, 4 * s, 0 * s, 7 * s, 0 * s, 10 * s);
    outerPath.cubicTo(0 * s, 13 * s, 2.5 * s, 15 * s, 5.5 * s, 15 * s);
    outerPath.lineTo(4.5 * s, 18 * s);
    outerPath.lineTo(8 * s, 15.5 * s);
    outerPath.cubicTo(8.5 * s, 15.5 * s, 9 * s, 15.5 * s, 9.5 * s, 15.5 * s);
    outerPath.cubicTo(13.5 * s, 15.5 * s, 16 * s, 13 * s, 16 * s, 10 * s);
    outerPath.cubicTo(16 * s, 7 * s, 13.5 * s, 4 * s, 9.5 * s, 4 * s);
    outerPath.close();
    canvas.drawPath(outerPath, paint);

    // 内层气泡（小，偏右下）
    final innerPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final innerPath = Path();
    innerPath.moveTo(13 * s, 9 * s);
    innerPath.cubicTo(10.5 * s, 9 * s, 9 * s, 11 * s, 9 * s, 13 * s);
    innerPath.cubicTo(9 * s, 15 * s, 10.5 * s, 16.5 * s, 12.5 * s, 16.5 * s);
    innerPath.cubicTo(13 * s, 16.5 * s, 13.5 * s, 16.5 * s, 14 * s, 16.5 * s);
    innerPath.lineTo(15.5 * s, 18 * s);
    innerPath.lineTo(15 * s, 16 * s);
    innerPath.cubicTo(16.5 * s, 15.5 * s, 17.5 * s, 14* s, 17.5 * s, 13 * s);
    innerPath.cubicTo(17.5 * s, 11 * s, 15.5 * s, 9 * s, 13 * s, 9 * s);
    innerPath.close();
    canvas.drawPath(innerPath, innerPaint);

    // 眼睛点 — 外层气泡
    final eyePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(4.5 * s, 9.5 * s), 0.9 * s, eyePaint);
    canvas.drawCircle(Offset(8 * s, 9.5 * s), 0.9 * s, eyePaint);

    // 眼睛点 — 内层气泡
    canvas.drawCircle(Offset(11.5 * s, 12.5 * s), 0.7 * s, eyePaint);
    canvas.drawCircle(Offset(14.5 * s, 12.5 * s), 0.7 * s, eyePaint);
  }

  @override
  bool shouldRepaint(covariant _WechatIconPainter old) =>
      old.color != color;
}
