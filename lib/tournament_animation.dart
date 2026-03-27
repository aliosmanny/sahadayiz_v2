import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:sahadayiz2/tournament_screen.dart';

class TournamentAnimationScreen extends StatefulWidget {
  const TournamentAnimationScreen({super.key});

  @override
  _TournamentAnimationScreenState createState() => _TournamentAnimationScreenState();
}

class _TournamentAnimationScreenState extends State<TournamentAnimationScreen> {
  @override
  void initState() {
    super.initState();
    _navigateToTournamentScreen();
  }

  void _navigateToTournamentScreen() {
    Future.delayed(const Duration(seconds: 5), () {
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const TournamentScreen()),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Lottie.asset('assets/images/live.json'),
      ),
    );
  }
}
