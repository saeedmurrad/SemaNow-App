import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../utilis/colors.dart';
import '../../controllers/Forgot Password Controller/controller.dart';

class ForgotScreen extends StatelessWidget {
  final PassauthController authController = Get.put(PassauthController());
  final TextEditingController emailController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Back Button
              IconButton(
                icon: Icon(Icons.arrow_back, color: Colors.black, size: 22),
                onPressed: () {
                  Navigator.pop(context);
                },
              ),
              SizedBox(height: 10),
              Center(
                child: Text(
                  "Forgot your password?",
                  style: GoogleFonts.poppins(
                      fontSize: 22, fontWeight: FontWeight.bold, color: AppColor.secondaryColor),
                ),
              ),
              SizedBox(height: 10),
              Center(
                child: Text(
                  "Enter your email address and we'll send you a link to reset your password",
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey),
                ),
              ),
              SizedBox(height: 40),

              // Email Field
              Text(
                "Your email",
                style: GoogleFonts.poppins(
                    color: AppColor.secondaryColor, fontSize: 17, fontWeight: FontWeight.w600),
              ),
              TextFormField(
                controller: emailController,
                decoration: InputDecoration(
                  enabledBorder: UnderlineInputBorder(
                    borderSide: BorderSide(color: Colors.grey),
                  ),
                  focusedBorder: UnderlineInputBorder(
                    borderSide: BorderSide(color: AppColor.secondaryColor),
                  ),
                  hintText: "Enter your email",
                  hintStyle: TextStyle(color: Colors.grey),
                ),
              ),
              SizedBox(height: 40),

              // Reset Button
              Obx(
                    () => ElevatedButton(
                  onPressed: authController.isLoading.value
                      ? null
                      : () {
                    authController.resetPassword(emailController.text.trim());
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: authController.isLoading.value ? Colors.grey : AppColor.secondaryColor,
                    minimumSize: Size(double.infinity, 50),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: authController.isLoading.value
                      ? CircularProgressIndicator(color: Colors.white)
                      : Text(
                    "Reset",
                    style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
