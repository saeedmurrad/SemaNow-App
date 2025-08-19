import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../utilis/colors.dart';
import '../../controllers/Sign Up Auth Controller/controller.dart';

class SignUpScreen extends StatelessWidget {
  final AuthController authController = Get.put(AuthController());
  final RxBool _showValidationErrors = false.obs;
  final ScrollController _scrollController = ScrollController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: GestureDetector(
          onTap: () => FocusScope.of(context).unfocus(),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconButton(
                  icon: Icon(Icons.arrow_back, color: Colors.black, size: 22),
                  onPressed: () => Navigator.pop(context),
                ),
                SizedBox(height: 10),
                Center(
                  child: Text(
                    "Sign Up with Email",
                    style: GoogleFonts.poppins(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: AppColor.secondaryColor),
                  ),
                ),
                SizedBox(height: 10),
                Center(
                  child: Text(
                    "Get chatting with friends and family today by signing up for our chat app!",
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.black),
                  ),
                ),
                SizedBox(height: 20),

                Expanded(
                  child: SingleChildScrollView(
                    controller: _scrollController,
                    physics: const ClampingScrollPhysics(),
                    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                    child: Obx(() {
                      // Add this to automatically scroll when keyboard appears
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (FocusScope.of(context).hasFocus) {
                          _scrollController.animateTo(
                            _scrollController.position.maxScrollExtent,
                            duration: Duration(milliseconds: 300),
                            curve: Curves.easeOut,
                          );
                        }
                      });

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildInputField(
                            "Your Name",
                            "Enter your name",
                            controller: authController.nameController,
                            isError: _showValidationErrors.value &&
                                authController.nameController.text.isEmpty,
                            errorText: "Please enter your name",
                            onTap: () {
                              _scrollController.animateTo(
                                0,
                                duration: Duration(milliseconds: 300),
                                curve: Curves.easeOut,
                              );
                            },
                          ),
                          _buildInputField(
                            "Your Email",
                            "Enter your email",
                            controller: authController.emailController,
                            isError: _showValidationErrors.value &&
                                authController.emailController.text.isEmpty,
                            errorText: "Please enter your email",
                          ),
                          _buildInputField(
                            "Password",
                            "Enter your password",
                            isPassword: true,
                            controller: authController.passwordController,
                            isError: _showValidationErrors.value &&
                                authController.passwordController.text.isEmpty,
                            errorText: "Please enter a password",
                          ),
                          _buildInputField(
                            "Confirm Password",
                            "Re-enter your password",
                            isPassword: true,
                            controller: authController.confirmPasswordController,
                            isError: _showValidationErrors.value &&
                                (authController.confirmPasswordController.text.isEmpty ||
                                    authController.passwordController.text !=
                                        authController.confirmPasswordController.text),
                            errorText: authController.confirmPasswordController.text.isEmpty
                                ? "Please confirm your password"
                                : "Passwords don't match",
                            onTap: () {
                              _scrollController.animateTo(
                                _scrollController.position.maxScrollExtent,
                                duration: Duration(milliseconds: 300),
                                curve: Curves.easeOut,
                              );
                            },
                          ),
                          Padding(
                            padding: const EdgeInsets.only(top: 10),
                            child: Align(
                              alignment: Alignment.topRight,
                              child: RichText(
                                text: TextSpan(
                                  style: GoogleFonts.poppins(fontSize: 14, color: Colors.black),
                                  children: [
                                    TextSpan(text: "Already have an account? "),
                                    TextSpan(
                                      text: "Log In",
                                      style: TextStyle(
                                          color: AppColor.secondaryColor,
                                          fontWeight: FontWeight.bold
                                      ),
                                      recognizer: TapGestureRecognizer()..onTap = () => Get.back(),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    }),
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.only(bottom: 20),
                  child: Obx(() => ElevatedButton(
                    onPressed: authController.isLoading.value
                        ? null
                        : () {
                      _showValidationErrors.value = true;
                      if (authController.nameController.text.isNotEmpty &&
                          authController.emailController.text.isNotEmpty &&
                          authController.passwordController.text.isNotEmpty &&
                          authController.confirmPasswordController.text.isNotEmpty &&
                          authController.passwordController.text ==
                              authController.confirmPasswordController.text) {
                        authController.createAccount(
                          authController.nameController.text.trim(),
                          authController.emailController.text.trim(),
                          authController.passwordController.text.trim(),
                          authController.confirmPasswordController.text.trim(),
                        );
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: authController.isLoading.value
                          ? Colors.grey
                          : AppColor.secondaryColor,
                      minimumSize: Size(double.infinity, 50),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)
                      ),
                    ),
                    child: authController.isLoading.value
                        ? CircularProgressIndicator(color: Colors.white)
                        : Text(
                      "Create an account",
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold
                      ),
                    ),
                  )),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInputField(
      String label,
      String hint, {
        bool isPassword = false,
        TextEditingController? controller,
        bool isError = false,
        String errorText = '',
        VoidCallback? onTap,
      }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.poppins(
                color: isError ? Colors.red : AppColor.secondaryColor,
                fontSize: 17,
                fontWeight: FontWeight.w600
            ),
          ),
          GestureDetector(
            onTap: onTap,
            child: TextFormField(
              controller: controller,
              obscureText: isPassword,
              decoration: InputDecoration(
                enabledBorder: UnderlineInputBorder(
                    borderSide: BorderSide(
                        color: isError ? Colors.red : Colors.grey
                    )
                ),
                focusedBorder: UnderlineInputBorder(
                    borderSide: BorderSide(
                        color: isError ? Colors.red : AppColor.secondaryColor
                    )
                ),
                hintText: hint,
                hintStyle: TextStyle(color: Colors.grey),
                errorText: isError ? errorText : null,
                errorStyle: TextStyle(color: Colors.red),
              ),
            ),
          ),
        ],
      ),
    );
  }
}