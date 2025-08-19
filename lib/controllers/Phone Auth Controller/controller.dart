import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';
import '../../screens/OTP Verification Screen/view.dart';

class PhoneAuthController extends GetxController {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  var phoneNumber = ''.obs;
  var verificationId = ''.obs;
  var isLoading = false.obs;

  void verifyPhoneNumber() async {
    try {
      isLoading.value = true;

      await _auth.verifyPhoneNumber(
        phoneNumber: phoneNumber.value,
        timeout: const Duration(seconds: 60),
        verificationCompleted: (PhoneAuthCredential credential) async {
          await _auth.signInWithCredential(credential);
          Get.snackbar("Success", "Auto-verification completed!");
        },
        verificationFailed: (FirebaseAuthException e) {
          isLoading.value = false;
          print("Verification failed: ${e.code}, ${e.message}");
          Get.snackbar("Error", e.message ?? "Verification failed");
        },
        codeSent: (String verificationId, int? resendToken) {
          this.verificationId.value = verificationId;
          isLoading.value = false;
          Get.to(() => OTPVerificationScreen(verificationId: verificationId));
        },
        codeAutoRetrievalTimeout: (String verificationId) {},
      );
    } catch (e) {
      isLoading.value = false;
      Get.snackbar("Error", "Something went wrong!");
    }
  }

  Future<bool> verifyOTP(String otp) async {
    try {
      isLoading.value = true;
      PhoneAuthCredential credential = PhoneAuthProvider.credential(
        verificationId: verificationId.value,
        smsCode: otp,
      );
      await _auth.signInWithCredential(credential);
      isLoading.value = false;
      return true; // OTP Verified
    } catch (e) {
      isLoading.value = false;
      return false; // OTP Invalid
    }
  }


}
