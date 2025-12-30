import 'package:flutter/material.dart';
import 'package:chatboxapp/onboarding/chatbox.dart';

class C extends StatefulWidget {
  const C({super.key});
  @override
  State<C> createState() => _CState();
}

class _CState extends State<C> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future.delayed(const Duration(seconds: 2), () {
        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const Chatbox()),
        );
      });
    });
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Image.asset(
          "assets/font/Chatbox.png",
          width: 120,
        ),
      ),
    );
  }
}
