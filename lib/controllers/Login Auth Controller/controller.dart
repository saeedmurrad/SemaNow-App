import 'package:chatapp/screens/Home%20Screen/view.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../screens/User Profile Screen/view.dart';

class LogauthController extends GetxController {
  static LogauthController instance = Get.find();

  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Observables
  var isLoading = false.obs;

  // Sign-In Function
  Future<void> signIn(String email, String password) async {
    if (email.isEmpty || password.isEmpty) {
      Get.snackbar("Error", "Email and password are required",
          backgroundColor: Colors.red, colorText: Colors.white);
      return;
    }

    try {
      isLoading(true);
      await _auth.signInWithEmailAndPassword(email: email, password: password);

      Get.offAll(() => ChatScreen()); // Navigate to Profile on Success
    } on FirebaseAuthException catch (e) {
      Get.snackbar("Error", e.message ?? "Something went wrong",
          backgroundColor: Colors.red, colorText: Colors.white);
    } finally {
      isLoading(false);
    }
  }
}
