import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pinput/pinput.dart';

import '../../controllers/Phone Auth Controller/controller.dart';
import '../../utilis/colors.dart';
import '../User Profile Screen/view.dart';

class OTPVerificationScreen extends StatelessWidget {
  final String verificationId;
  final PhoneAuthController authController = Get.find();

  OTPVerificationScreen({required this.verificationId});

  @override
  Widget build(BuildContext context) {
    TextEditingController otpController = TextEditingController();

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(
          "Verify Phone",
          style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            Text(
              "Verify Phone",
              style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 10),
            Text(
              "Code has been sent to your number!",
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(fontSize: 14, color: Colors.grey),
            ),
            SizedBox(height: 30),
            Pinput(
              length: 6,
              controller: otpController,
              showCursor: true,
              onCompleted: (pin) {
                print("Entered OTP: $pin");
              },
            ),
            SizedBox(height: 20),
            Text(
              "Didn't get OTP Code?",
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(fontSize: 14, color: Colors.black),
            ),
            TextButton(
              onPressed: () {
                // TODO: Implement OTP resend logic here
              },
              child: Text(
                "Resend Code",
                style: GoogleFonts.poppins(fontSize: 14, color: AppColor.secondaryColor),
              ),
            ),
            Spacer(),
            SizedBox(
              width: double.infinity,
              child: Obx(() => ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColor.secondaryColor,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: authController.isLoading.value
                    ? null
                    : () async {
                  bool isVerified = await authController.verifyOTP(otpController.text);
                  if (isVerified) {
                    // Get.off(() => ProfileScreen()); // Navigate to ProfileScreen on success
                  } else {
                    Get.snackbar("Error", "Invalid OTP. Please try again.",
                        backgroundColor: Colors.red.withOpacity(0.8),
                        colorText: Colors.white);
                  }
                },
                child: authController.isLoading.value
                    ? CircularProgressIndicator(color: Colors.white)
                    : Text(
                  "Next",
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              )),
            ),
            SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}
