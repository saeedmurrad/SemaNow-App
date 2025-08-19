// controllers/MessageController.dart
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';

class MessageController extends GetxController {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // States
  final RxBool _isBlocked = false.obs;
  final RxBool _isBlockedByOther = false.obs;
  final RxBool _isMember = true.obs;
  final RxBool _isLoading = false.obs;

  // Getters
  bool get isBlocked => _isBlocked.value;
  bool get isBlockedByOther => _isBlockedByOther.value;
  bool get isMember => _isMember.value;
  bool get isLoading => _isLoading.value;

  String? currentUserId;
  String? chatRoomId;
  String? peerUserId;

  @override
  void onInit() {
    currentUserId = _auth.currentUser?.uid;
    super.onInit();
  }

  void initialize(String chatRoomId, String peerUserId, bool isGroup) {
    this.chatRoomId = chatRoomId;
    this.peerUserId = peerUserId;
    if (!isGroup) {
      _checkBlockStatus();
    }
  }

  Future<void> _checkBlockStatus() async {
    if (currentUserId == null || peerUserId == null) return;

    try {
      _isLoading(true);
      final currentUserDoc = await _firestore.collection('users').doc(currentUserId).get();
      final peerDoc = await _firestore.collection('users').doc(peerUserId).get();

      final currentBlockedUsers = List<String>.from(currentUserDoc['blockedUsers'] ?? []);
      final peerBlockedUsers = List<String>.from(peerDoc['blockedUsers'] ?? []);

      _isBlocked.value = currentBlockedUsers.contains(peerUserId);
      _isBlockedByOther.value = peerBlockedUsers.contains(currentUserId);
    } catch (e) {
      Get.snackbar('Error', 'Failed to check block status: $e');
    } finally {
      _isLoading(false);
    }
  }

  Future<void> blockUser() async {
    if (currentUserId == null || peerUserId == null || chatRoomId == null) return;

    try {
      _isLoading(true);
      await _firestore.collection('users').doc(currentUserId).update({
        'blockedUsers': FieldValue.arrayUnion([peerUserId!])
      });

      await _firestore.collection('chats').doc(chatRoomId).update({
        'isBlocked': true,
        'blockedBy': currentUserId,
        'blockedAt': FieldValue.serverTimestamp(),
      });

      _isBlocked.value = true;
      Get.snackbar('Success', 'User blocked successfully');
    } catch (e) {
      Get.snackbar('Error', 'Failed to block user: $e');
    } finally {
      _isLoading(false);
    }
  }

  Future<void> unblockUser() async {
    if (currentUserId == null || peerUserId == null || chatRoomId == null) return;

    try {
      _isLoading(true);
      await _firestore.collection('users').doc(currentUserId).update({
        'blockedUsers': FieldValue.arrayRemove([peerUserId!])
      });

      await _firestore.collection('chats').doc(chatRoomId).update({
        'isBlocked': false,
        'blockedBy': null,
        'blockedAt': null,
      });

      _isBlocked.value = false;
      Get.snackbar('Success', 'User unblocked successfully');
    } catch (e) {
      Get.snackbar('Error', 'Failed to unblock user: $e');
    } finally {
      _isLoading(false);
    }
  }

  Future<void> reportUser(String reason) async {
    if (currentUserId == null || peerUserId == null || chatRoomId == null) return;

    try {
      _isLoading(true);
      await _firestore.collection('reports').add({
        'reporterId': currentUserId,
        'reportedUserId': peerUserId,
        'reason': reason,
        'chatRoomId': chatRoomId,
        'timestamp': FieldValue.serverTimestamp(),
        'status': 'pending',
      });

      Get.snackbar('Success', 'Report submitted successfully');
    } catch (e) {
      Get.snackbar('Error', 'Failed to submit report: $e');
    } finally {
      _isLoading(false);
    }
  }

  // Group related functions
  StreamSubscription<DocumentSnapshot>? _groupSubscription;

  void setupGroupListener(String chatRoomId) {
    _groupSubscription = _firestore.collection('chats').doc(chatRoomId).snapshots().listen((snapshot) {
      if (!snapshot.exists) {
        handleGroupExit();
        return;
      }

      final members = List<String>.from(snapshot['members'] ?? []);
      _isMember.value = members.contains(currentUserId);

      if (!_isMember.value) {
        handleGroupExit();
      }
    });
  }

  void handleGroupExit() {
    _isMember.value = false;
    Get.snackbar('Info', 'You are no longer a member of this group');
  }

  @override
  void onClose() {
    _groupSubscription?.cancel();
    super.onClose();
  }
}