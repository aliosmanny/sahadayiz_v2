
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'dart:ui';

class LoadingAnimationScreen extends StatefulWidget {
  final String animationPath;
  final Widget destinationScreen;
  final int durationInSeconds;

  const LoadingAnimationScreen({
    Key? key,
    required this.animationPath,
    required this.destinationScreen,
    this.durationInSeconds = 5,
  }) : super(key: key);

  @override
  _LoadingAnimationScreenState createState() => _LoadingAnimationScreenState();
}

class _LoadingAnimationScreenState extends State<LoadingAnimationScreen> {
  @override
  void initState() {
    super.initState();
    _navigateToNextScreen();
  }

  void _navigateToNextScreen() {
    Future.delayed(Duration(seconds: widget.durationInSeconds), () {
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => widget.destinationScreen),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.blue.withOpacity(0.3),
                  Colors.purple.withOpacity(0.3),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),
          BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(
              color: Colors.black.withOpacity(0.5),
            ),
          ),
          const AnimatedCircles(),
          Center(
            child: Lottie.asset(
              widget.animationPath,
              width: 200,
              height: 200,
              fit: BoxFit.fill,
            ),
          ),
        ],
      ),
    );
  }
}

class AnimatedCircles extends StatefulWidget {
  const AnimatedCircles({Key? key}) : super(key: key);

  @override
  _AnimatedCirclesState createState() => _AnimatedCirclesState();
}

class _AnimatedCirclesState extends State<AnimatedCircles>
    with TickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 5),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _CirclesPainter(_controller),
      child: Container(),
    );
  }
}

class _CirclesPainter extends CustomPainter {
  final Animation<double> animation;

  _CirclesPainter(this.animation) : super(repaint: animation);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.white.withOpacity(0.1);

    for (int i = 0; i < 5; i++) {
      final double radius = (animation.value * size.width) % (size.width / 2);
      final double x = (size.width / 2) +
          (i % 2 == 0 ? 1 : -1) * (radius * i / 2);
      final double y = (size.height / 2) +
          (i % 3 == 0 ? 1 : -1) * (radius * i / 3);

      canvas.drawCircle(Offset(x, y), radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    return true;
  }
}
