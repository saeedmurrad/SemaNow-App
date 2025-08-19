// controllers/group_binding.dart
import 'package:chatapp/controllers/Group%20Controller/controller.dart';
import 'package:get/get.dart';

import '../Chat Conroller/controller.dart';

class GroupBinding implements Bindings {
  @override
  void dependencies() {
    // Make sure ChatController is initialized first
    Get.lazyPut<ChatController>(() => ChatController());
    // Then initialize GroupController
    Get.lazyPut<GroupController>(() => GroupController());
  }
}