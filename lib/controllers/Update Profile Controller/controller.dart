import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import '../../model/User Model/model.dart';

class UpdateProfileController extends GetxController {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Rx<File?> selectedImage = Rx<File?>(null);
  RxBool isLoading = false.obs;
  RxBool isUpdated = false.obs; // Added this line
  Rx<UserModel?> userModel = Rx<UserModel?>(null);

  TextEditingController nameController = TextEditingController();
  TextEditingController emailController = TextEditingController();

  @override
  void onInit() {
    super.onInit();
    fetchUserData();
  }

  Future<void> fetchUserData() async {
    String? uid = _auth.currentUser?.uid;
    if (uid == null) {
      Get.snackbar("Error", "User not logged in!");
      return;
    }

    try {
      DocumentSnapshot doc = await _firestore.collection("users").doc(uid).get();
      if (doc.exists) {
        userModel.value = UserModel.fromMap(doc.data() as Map<String, dynamic>);
        nameController.text = userModel.value!.name;
        emailController.text = userModel.value!.email;
      }
    } catch (e) {
      Get.snackbar("Error", "Failed to fetch user data");
    }
  }

  Future<void> pickImage() async {
    try {
      final pickedFile = await ImagePicker().pickImage(source: ImageSource.gallery);
      if (pickedFile != null) {
        selectedImage.value = File(pickedFile.path);
      }
    } catch (e) {
      Get.snackbar("Error", "Failed to pick image: ${e.toString()}");
    }
  }

  Future<String?> uploadImage(File imageFile, String uid) async {
    try {
      String filePath = 'profile_images/$uid.jpg';
      TaskSnapshot uploadTask = await _storage.ref(filePath).putFile(imageFile);
      return await uploadTask.ref.getDownloadURL();
    } catch (e) {
      Get.snackbar("Error", "Failed to upload image");
      return null;
    }
  }

  Future<void> updateUserData() async {
    isLoading.value = true;
    String? uid = _auth.currentUser?.uid;
    if (uid == null) {
      Get.snackbar("Error", "User not logged in!");
      isLoading.value = false;
      return;
    }

    try {
      String? imageUrl = userModel.value?.profileImage;
      if (selectedImage.value != null) {
        imageUrl = await uploadImage(selectedImage.value!, uid);
      }

      UserModel updatedUser = UserModel(
        uid: uid,
        name: nameController.text.trim(),
        email: emailController.text.trim(),
        profileImage: imageUrl ?? "",
      );

      await _firestore.collection("users").doc(uid).update(updatedUser.toMap());
      userModel.value = updatedUser;
      isUpdated.value = true; // Mark as updated
      Get.back(); // Return to previous screen after update
      Get.snackbar("Success", "Profile updated successfully!");
    } catch (e) {
      Get.snackbar("Error", "Failed to update user data: ${e.toString()}");
    } finally {
      isLoading.value = false;
    }
  }
}