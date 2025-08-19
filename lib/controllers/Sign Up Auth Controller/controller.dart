import 'package:chatapp/screens/Splash%20Screen/view.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../screens/Home Screen/view.dart';
import '../../screens/User Profile Screen/view.dart';
import '../Chat Conroller/controller.dart';

class StaticData {
  static String tokenId = ''; // Store current device's FCM token
}

class AuthController extends GetxController {
  static AuthController instance = Get.find();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final ChatController _chatController = Get.put(ChatController());

  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();

  var isLoading = false.obs;

  @override
  void onInit() {
    super.onInit();

    initializeFirebaseMessaging();

    // Listen to authentication state changes
    _auth.authStateChanges().listen((User? user) async {
      if (user != null) {
        await getToken(); // Automatically update Firestore with FCM token
      }
    });
  }

  Future<void> initializeFirebaseMessaging() async {
    // Request initial token
    await getToken();
    // Listen for token refresh
    _firebaseMessaging.onTokenRefresh.listen((newToken) async {
      StaticData.tokenId = newToken;
      print('Token refreshed: $newToken');
      // Update token in Firestore for the current user
      if (_auth.currentUser != null) {
        await _firestore
            .collection('users')
            .doc(_auth.currentUser!.uid)
            .update({
          'fcmTokens': newToken,
        });
      }
    });
  }

  Future<void> getToken() async {
    try {
      String? token = await _firebaseMessaging.getToken();
      if (token != null && _auth.currentUser != null) {
        StaticData.tokenId = token;
        print('FCM Token: $token');
        await _firestore
            .collection('users')
            .doc(_auth.currentUser!.uid)
            .update({
          'fcmTokens': token,
        });
      }
    } catch (e) {
      print('Error getting FCM token: $e');
    }
  }

  /// Signup with email/password and save FCM token
  Future<void> createAccount(String name, String email, String password,
      String confirmPassword) async {
    if ([name, email, password, confirmPassword].any((e) => e.isEmpty)) {
      Get.snackbar('Error', 'All fields are required',
          backgroundColor: Colors.red, colorText: Colors.white);
      return;
    }
    if (password != confirmPassword) {
      Get.snackbar('Error', 'Passwords do not match',
          backgroundColor: Colors.red, colorText: Colors.white);
      return;
    }

    isLoading(true);
    try {
      final userCredential = await _auth.createUserWithEmailAndPassword(
          email: email, password: password);
      final user = userCredential.user;
      if (user == null) throw 'User creation failed';

      await _firestore.collection('users').doc(user.uid).set({
        'uid': user.uid,
        'name': name,
        'email': email,
        'createdAt': FieldValue.serverTimestamp(),
        'profileCompleted': false,
        'fcmTokens': StaticData.tokenId,
      });

      Get.offAll(() => ProfileScreen(userEmail: email, userName: name));
    } catch (e) {
      Get.snackbar('Signup Error', e.toString(),
          backgroundColor: Colors.red, colorText: Colors.white);
      await _auth.currentUser?.delete(); // Rollback if failed
    } finally {
      isLoading(false);
    }
  }

  /// Login and update FCM token
  Future<void> signIn(String email, String password) async {
    if (email.isEmpty || password.isEmpty) {
      Get.snackbar("Error", "Email and password are required",
          backgroundColor: Colors.red, colorText: Colors.white);
      return;
    }

    isLoading(true);
    try {
      final userCredential = await _auth.signInWithEmailAndPassword(
          email: email, password: password);

      // Wait for auth state to be settled
      await Future.delayed(Duration(seconds: 1));
      final currentUser = FirebaseAuth.instance.currentUser;

      if (currentUser != null) {
        final token = await _firebaseMessaging.getToken();
        if (token != null) {
          StaticData.tokenId = token;
          await _firestore.collection('users').doc(currentUser.uid).update({
            'fcmTokens': token,
          });
          print('FCM token updated after login: $token');
        }
      }

      Get.offAll(() => ChatScreen());
    } on FirebaseAuthException catch (e) {
      Get.snackbar("Login Error", e.message ?? "Authentication failed",
          backgroundColor: Colors.red, colorText: Colors.white);
    } finally {
      isLoading(false);
    }
  }

  /// Logout user and remove token from Firestore
  Future<void> logout() async {
    try {
      // Clear FCM token in Firestore
      if (_auth.currentUser != null) {
        await _firestore
            .collection('users')
            .doc(_auth.currentUser!.uid)
            .update({
          'fcmTokens': '',
        });
      }
      await _auth.signOut();
      StaticData.tokenId = '';

      Get.offAll(SplashScreen());
    } catch (e) {
      Get.snackbar('Logout Error', e.toString(),
          backgroundColor: Colors.red, colorText: Colors.white);
    }
  }
}
