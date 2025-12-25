import 'package:flutter/material.dart';

class SignedInScreen extends StatelessWidget {
  const SignedInScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFFFFF1EB),
        foregroundColor: const Color(0xFFA44A3F),
        elevation: 0,
        title: const Text('Welcome'),
        centerTitle: true,
      ),
      backgroundColor: const Color(0xFFFFF1EB),
      body: const Center(
        child: Text(
          'You are now logged in!',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Color(0xFFA44A3F),
          ),
        ),
      ),
    );
  }
}
