import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'login_screen.dart';

class AnimationScreen extends StatefulWidget {
  const AnimationScreen({super.key});

  @override
  State<AnimationScreen> createState() => _AnimationScreenState();
}

class _AnimationScreenState extends State<AnimationScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fieldAnimation;
  late Animation<double> _spotlightAnimation;
  late Animation<double> _ballAnimation;
  late Animation<double> _titleAnimation;
  late Animation<double> _sloganAnimation;

  // Renk paleti 🎨
  static const Color deepGreen = Color(0xFF062E12);
  static const Color brightMint = Color(0xFF00FFC6);
  static const Color fieldLine = Color(0xFFB7FFE2);

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      duration: const Duration(milliseconds: 4500),
      vsync: this,
    );

    _fieldAnimation = _createAnimation(0.0, 0.55);
    _spotlightAnimation = _createAnimation(0.1, 0.6, curve: Curves.easeIn);
    _ballAnimation = _createAnimation(0.55, 0.7, curve: Curves.elasticOut);
    _titleAnimation = _createAnimation(0.7, 0.9, curve: Curves.easeOut);
    _sloganAnimation = _createAnimation(0.9, 1.0, curve: Curves.easeIn);

    _controller.forward();

    Timer(const Duration(seconds: 6), () {
      if (mounted) {
        Navigator.of(context).pushReplacement(
          PageRouteBuilder(
            pageBuilder: (context, animation, secondaryAnimation) =>
            const LoginScreen(),
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
              return FadeTransition(opacity: animation, child: child);
            },
          ),
        );
      }
    });
  }

  Animation<double> _createAnimation(double begin, double end,
      {Curve curve = Curves.easeInOut}) {
    return Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Interval(begin, end, curve: curve),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Color(0xFF041F0D),
              Color(0xFF0B4B2B),
            ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            return Stack(
              alignment: Alignment.center,
              children: [
                // Spotlight efekti
                Container(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment.center,
                      radius: 1.5 * _spotlightAnimation.value,
                      colors: [
                        brightMint.withOpacity(0.3 * _spotlightAnimation.value),
                        Colors.transparent,
                      ],
                      stops: const [0.0, 1.0],
                    ),
                  ),
                ),

                // Saha çizimleri
                CustomPaint(
                  size: MediaQuery.of(context).size,
                  painter: FullFieldPainter(
                    progress: _fieldAnimation.value,
                    color: fieldLine,
                  ),
                ),

                // Top
                Transform.scale(
                  scale: _ballAnimation.value,
                  child: Icon(
                    Icons.sports_soccer,
                    color: brightMint.withOpacity(0.9),
                    size: 46,
                    shadows: [
                      Shadow(
                        blurRadius: 20,
                        color: brightMint.withOpacity(0.6),
                      )
                    ],
                  ),
                ),

                // Yazılar
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Spacer(flex: 5),
                    _buildAnimatedText("SAHADAYIZ", _titleAnimation),
                    const SizedBox(height: 10),
                    Opacity(
                      opacity: _sloganAnimation.value,
                      child: Text(
                        'Organize ol. Oyuna başla.',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.8),
                          fontSize: 18,
                          fontWeight: FontWeight.w400,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                    const Spacer(flex: 2),
                  ],
                )
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildAnimatedText(String text, Animation<double> animation) {
    return Opacity(
      opacity: animation.value,
      child: Transform.translate(
        offset: Offset(0, 20 * (1 - animation.value)),
        child: Text(
          text,
          style: TextStyle(
            color: brightMint,
            fontSize: 50,
            fontWeight: FontWeight.w900,
            letterSpacing: 2.5,
            shadows: [
              Shadow(
                blurRadius: 15,
                color: brightMint.withOpacity(0.7),
              ),
              const Shadow(
                blurRadius: 8,
                color: Colors.black45,
                offset: Offset(2, 2),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class FullFieldPainter extends CustomPainter {
  final double progress;
  final Color color;
  FullFieldPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withOpacity(0.8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2;

    final center = Offset(size.width / 2, size.height / 2);

    void drawAnimatedPath(Path path, double start, double end) {
      if (progress > start) {
        final currentProgress = (progress - start) / (end - start);
        final pathMetric = path.computeMetrics().first;
        final extractPath = pathMetric.extractPath(
            0.0, pathMetric.length * min(currentProgress, 1.0));
        canvas.drawPath(extractPath, paint);
      }
    }

    // Ana sınır
    Path boundary = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height));
    drawAnimatedPath(boundary, 0.0, 0.4);

    // Orta çizgi
    Path midLine = Path()
      ..moveTo(0, center.dy)
      ..lineTo(size.width, center.dy);
    drawAnimatedPath(midLine, 0.3, 0.6);

    // Orta daire
    if (progress > 0.5) {
      final circleProgress = min((progress - 0.5) / 0.3, 1.0);
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: size.width * 0.18),
        0,
        2 * pi * circleProgress,
        false,
        paint,
      );
    }

    // Ceza sahaları ve kale alanları ⚽
    final penaltyBoxWidth = size.width * 0.7;
    final penaltyBoxHeight = size.height * 0.2;
    final goalBoxWidth = size.width * 0.3;
    final goalBoxHeight = size.height * 0.08;

    // Üst ceza sahası
    final topPenalty = Rect.fromCenter(
      center: Offset(center.dx, penaltyBoxHeight / 2),
      width: penaltyBoxWidth,
      height: penaltyBoxHeight,
    );
    Path topPenaltyPath = Path()
      ..moveTo(topPenalty.left, 0)
      ..lineTo(topPenalty.left, topPenalty.bottom)
      ..lineTo(topPenalty.right, topPenalty.bottom)
      ..lineTo(topPenalty.right, 0);
    drawAnimatedPath(topPenaltyPath, 0.7, 0.9);

    // Üst kale alanı
    final topGoal = Rect.fromCenter(
      center: Offset(center.dx, goalBoxHeight / 2),
      width: goalBoxWidth,
      height: goalBoxHeight,
    );
    Path topGoalPath = Path()
      ..moveTo(topGoal.left, 0)
      ..lineTo(topGoal.left, topGoal.bottom)
      ..lineTo(topGoal.right, topGoal.bottom)
      ..lineTo(topGoal.right, 0);
    drawAnimatedPath(topGoalPath, 0.75, 1.0);

    // Alt ceza sahası
    final bottomPenalty = Rect.fromCenter(
      center: Offset(center.dx, size.height - (penaltyBoxHeight / 2)),
      width: penaltyBoxWidth,
      height: penaltyBoxHeight,
    );
    Path bottomPenaltyPath = Path()
      ..moveTo(bottomPenalty.left, size.height)
      ..lineTo(bottomPenalty.left, bottomPenalty.top)
      ..lineTo(bottomPenalty.right, bottomPenalty.top)
      ..lineTo(bottomPenalty.right, size.height);
    drawAnimatedPath(bottomPenaltyPath, 0.7, 0.9);

    // Alt kale alanı
    final bottomGoal = Rect.fromCenter(
      center: Offset(center.dx, size.height - (goalBoxHeight / 2)),
      width: goalBoxWidth,
      height: goalBoxHeight,
    );
    Path bottomGoalPath = Path()
      ..moveTo(bottomGoal.left, size.height)
      ..lineTo(bottomGoal.left, bottomGoal.top)
      ..lineTo(bottomGoal.right, bottomGoal.top)
      ..lineTo(bottomGoal.right, size.height);
    drawAnimatedPath(bottomGoalPath, 0.75, 1.0);
  }

  @override
  bool shouldRepaint(covariant FullFieldPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}