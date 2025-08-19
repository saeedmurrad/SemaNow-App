import 'dart:async';
import 'package:flutter/material.dart';
import '../OnBoarding Screen/view.dart';

class SplashScreen extends StatefulWidget {
  @override
  _SplashScreenState createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    // Start timer and navigate to OnboardingScreen after 3 seconds
    Timer(Duration(seconds: 3), () {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => OnboardingScreen()),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white, // Set background color to black
      body: Center(
        child: Image.asset(
          "assets/images/logo.png", // Path to logo image
          width: 200, // Adjust width as needed
          height: 200, // Adjust height as needed
          fit: BoxFit.contain,
        ),
      ),
    );
  }
}
