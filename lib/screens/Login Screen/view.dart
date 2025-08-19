import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../controllers/Login Auth Controller/controller.dart';
import '../../utilis/colors.dart';
import '../Forgot Screen/view.dart';
import '../Sign Up Screen/view.dart';

class LoginScreen extends StatelessWidget {
  final LogauthController authController = Get.put(LogauthController());
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    double screenHeight = MediaQuery.of(context).size.height; // Get screen height
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: GestureDetector(
          onTap: () => FocusScope.of(context).unfocus(), // Dismiss keyboard on tap
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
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
                      "Log in to SemaNow",
                      style: GoogleFonts.poppins(fontSize: 22, fontWeight: FontWeight.bold,
                          color: AppColor.secondaryColor),
                    ),
                  ),
                  SizedBox(height: 10),
                  Center(
                    child: Text(
                      "Welcome back! Sign in using your social account or email to continue.",
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(color: Colors.black),
                    ),
                  ),
                  SizedBox(height: 20),

                  // Input Fields
                  _buildInputField("Your Email", "Enter your email", controller: emailController),
                  _buildInputField("Password", "Enter your password", isPassword: true, controller: passwordController),

                  // Don't have an account? Sign Up
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Align(
                      alignment: Alignment.topRight,
                      child: RichText(
                        text: TextSpan(
                          style: GoogleFonts.poppins(fontSize: 14, color: Colors.black),
                          children: [
                            TextSpan(text: "Don't have an account? "),
                            TextSpan(
                              text: "Sign Up",
                              style: TextStyle(
                                color: AppColor.secondaryColor,
                                fontWeight: FontWeight.bold,
                              ),
                              recognizer: TapGestureRecognizer()..onTap = () {
                                Get.to(() => SignUpScreen());
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  SizedBox(height: screenHeight * 0.03), // Adaptive spacing

                  // Login Button
                  Padding(
                    padding: const EdgeInsets.only(bottom: 20),
                    child: Obx(
                          () => ElevatedButton(
                        onPressed: authController.isLoading.value
                            ? null
                            : () {
                          authController.signIn(
                            emailController.text.trim(),
                            passwordController.text.trim(),
                          );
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
                          "Log in",
                          style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ),

                  SizedBox(height: 10),
                  Center(
                    child: TextButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => ForgotScreen()),
                        );
                      },
                      child: Text("Forgot password?", style: TextStyle(color: AppColor.secondaryColor)),
                    ),
                  ),
                  // Padding(
                  //   padding: const EdgeInsets.only(top: 10),
                  //   child: Align(
                  //
                  //     child: RichText(
                  //       text: TextSpan(
                  //         style: GoogleFonts.poppins(fontSize: 14, color: Colors.black),
                  //         children: [
                  //           TextSpan(text: "Or Login Via "),
                  //           TextSpan(
                  //             text: "Phone Number",
                  //             style: TextStyle(
                  //               color: AppColor.secondaryColor,
                  //               fontWeight: FontWeight.bold,
                  //             ),
                  //             recognizer: TapGestureRecognizer()..onTap = () {
                  //               Get.to(() => PhoneNumberScreen());
                  //             },
                  //           ),
                  //         ],
                  //       ),
                  //     ),
                  //   ),
                  // ),
                  SizedBox(height: 20), // Final spacing
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // Widget for Input Fields
  Widget _buildInputField(String label, String hint,
      {bool isPassword = false, TextEditingController? controller}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.poppins(color: AppColor.secondaryColor, fontSize: 17, fontWeight: FontWeight.w600),
          ),
          TextFormField(
            controller: controller,
            obscureText: isPassword,
            decoration: InputDecoration(
              enabledBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: Colors.grey),
              ),
              focusedBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: AppColor.secondaryColor),
              ),
              hintText: hint,
              hintStyle: TextStyle(color: Colors.grey),
            ),
          ),
        ],
      ),
    );
  }
}
