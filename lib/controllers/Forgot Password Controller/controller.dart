import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class PassauthController extends GetxController {
  static PassauthController instance = Get.find();

  final FirebaseAuth _auth = FirebaseAuth.instance;

  var isLoading = false.obs;

  // Forgot Password Function
  Future<void> resetPassword(String email) async {
    if (email.isEmpty) {
      Get.snackbar("Error", "Email field cannot be empty",
          backgroundColor: Colors.red, colorText: Colors.white);
      return;
    }

    try {
      isLoading(true);
      await _auth.sendPasswordResetEmail(email: email);
      Get.snackbar("Success", "Password reset link sent! Check your email",
          backgroundColor: Color(0xff65dba7), colorText: Colors.white);
    } on FirebaseAuthException catch (e) {
      Get.snackbar("Error", e.message ?? "Something went wrong",
          backgroundColor: Colors.red, colorText: Colors.white);
    } finally {
      isLoading(false);
    }
  }
}
