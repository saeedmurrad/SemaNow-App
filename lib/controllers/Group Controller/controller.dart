// controllers/group_controller.dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../../screens/Messages Screen/view.dart';
import '../Chat Conroller/controller.dart';

class GroupController extends GetxController {

  late ChatController chatController = Get.find();

  final TextEditingController groupNameController = TextEditingController();
  final TextEditingController searchController = TextEditingController();

  final RxList<String> selectedUsers = <String>[].obs;
  final Rx<File?> groupImage = Rx<File?>(null);
  final RxString searchQuery = ''.obs;
  final RxBool isLoading = false.obs;

  @override
  void onInit() {
    super.onInit();
    // Initialize chatController safely
    chatController = Get.find<ChatController>();
  }

  @override
  void onClose() {
    groupNameController.dispose();
    searchController.dispose();
    super.onClose();
  }

  Future<void> pickGroupImage() async {
    try {
      final image = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 85,
      );
      if (image != null) {
        groupImage.value = File(image.path);
      }
    } catch (e) {
      Get.snackbar(
        "Error",
        "Failed to pick image: ${e.toString()}",
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  void toggleUserSelection(String userId) {
    if (selectedUsers.contains(userId)) {
      selectedUsers.remove(userId);
    } else {
      selectedUsers.add(userId);
    }
  }

  Future<void> createGroup() async {
    if (groupNameController.text.isEmpty) {
      Get.snackbar(
        "Error",
        "Please enter a group name",
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    if (selectedUsers.isEmpty) {
      Get.snackbar(
        "Error",
        "Please select at least one member",
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    try {
      isLoading.value = true;

      final groupId = await chatController.createGroupChat(
        groupName: groupNameController.text,
        memberIds: selectedUsers,
        groupImage: groupImage.value,
      );

      Get.off(
            () => MessageScreen(
          chatRoomId: groupId,
          name: groupNameController.text,
          avatar: groupImage.value?.path ?? "",
          userID: chatController.currentUserId,
          isGroup: true,
          adminId: chatController.currentUserId,
        ),
      );

      Get.snackbar(
        "Success",
        "Group created successfully",
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.green,
        colorText: Colors.white,
      );
    } catch (e) {
      Get.snackbar(
        "Error",
        "Failed to create group: ${e.toString()}",
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    } finally {
      isLoading.value = false;
    }
  }
}