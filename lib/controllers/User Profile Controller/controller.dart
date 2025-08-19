import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';

import '../../model/User Model/model.dart';
import '../../screens/Home Screen/view.dart';// Import HomeScreen

class ProfileController extends GetxController {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  static ProfileController get instance => Get.find();
  Rx<File?> selectedImage = Rx<File?>(null);
  RxBool isLoading = false.obs;

  Future<void> pickImage() async {
    final pickedFile = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      selectedImage.value = File(pickedFile.path);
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

  Future<void> saveUserData(String uid, String name, String email) async {
    isLoading.value = true;
    try {
      String? imageUrl;
      if (selectedImage.value != null) {
        imageUrl = await uploadImage(selectedImage.value!, uid);
      }

      UserModel user = UserModel(
        uid: uid,
        name: name,
        email: email,
        profileImage: imageUrl ?? "",
      );

      await _firestore
          .collection("users")
          .doc(uid)
          .set(user.toMap(), SetOptions(merge: true));

      Get.snackbar("Success", "Profile updated successfully!");
      Get.offAll(() => ChatScreen());
    } catch (e) {
      Get.snackbar("Error", "Failed to save user data");
    } finally {
      isLoading.value = false;
    }
  }


  Future<UserModel> getUserInfo() async {
    try {
      String uid = FirebaseAuth.instance.currentUser?.uid ?? '';
      DocumentSnapshot userDoc =
      await FirebaseFirestore.instance.collection('users').doc(uid).get();

      if (userDoc.exists) {
        // Explicitly cast the data to Map<String, dynamic>
        Map<String, dynamic> userData = userDoc.data() as Map<String, dynamic>;
        return UserModel.fromMap(userData);
      } else {
        // Handle the case where user information is not found
        return UserModel(uid: "", name: "", email: "", profileImage: ""); // You might want to handle this better
      }
    } catch (e) {
      // Handle exceptions
      print(e.toString());
      return UserModel(uid: "", name: "", email: "", profileImage: "");
    }
  }
}
