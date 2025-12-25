import 'package:flutter/material.dart';
import 'dart:async';

class SplashScreen extends StatefulWidget {
  final bool amplifyReady;

  const SplashScreen({
    Key? key,
    required this.amplifyReady,
  }) : super(key: key);

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();

    // Wait 3 seconds, then go to login screen
    Timer(const Duration(seconds: 3), _goNext);
  }

  void _goNext() {
    // Later you can use widget.amplifyReady to decide where to go
    Navigator.pushReplacementNamed(context, '/login');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFCEBE7),
      body: Center(
        child: Image.asset(
          'assets/Images/Defenda_LOGO2.png',
          width: 400,
          height: 400,
        ),
      ),
    );
  }
}
