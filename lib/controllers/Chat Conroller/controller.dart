import 'dart:convert';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:hive/hive.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:logger/logger.dart';
import 'package:open_file/open_file.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:uuid/uuid.dart';
import 'package:video_thumbnail/video_thumbnail.dart';
import 'package:path_provider/path_provider.dart';
import 'package:mime/mime.dart';
import 'package:http/http.dart' as http;

import '../services/Notification Services/services.dart'
    show NotificationService;
import '../services/get_service_key.dart';

class ChatController extends GetxController {
  // Controllers and Instances
  final Logger _logger = Logger();
  TextEditingController messageController = TextEditingController();
  final FirebaseFirestore firestore = FirebaseFirestore.instance;
  final FirebaseAuth auth = FirebaseAuth.instance;
  final FirebaseStorage storage = FirebaseStorage.instance;
  final ImagePicker imagePicker = ImagePicker();
  final Uuid uuid = Uuid();
  final String downloadFolderName = 'SemaNow';
  final isMessageEmpty = true.obs; // Initialize as true (empty)

  // Observables
  var isSending = false.obs;
  var uploadProgress = 0.0.obs;
  DocumentSnapshot? lastMessage;
  RxBool isTyping = false.obs;
  UploadTask? currentUploadTask;

  // Getters
  String get currentUserId => auth.currentUser?.uid ?? '';

  /* ---------------------------- Message Handling ---------------------------- */

  Stream<List<DocumentSnapshot>> getMessages(String chatRoomId) {
    return firestore
        .collection("chats")
        .doc(chatRoomId)
        .collection("messages")
        .orderBy("timestamp", descending: true)
        .limit(20)
        .snapshots()
        .map((snapshot) => snapshot.docs);
  }

  Future<List<DocumentSnapshot>> fetchMoreMessages(String chatRoomId) async {
    if (lastMessage == null) return [];

    final newMessages = await firestore
        .collection("chats")
        .doc(chatRoomId)
        .collection("messages")
        .orderBy("timestamp", descending: true)
        .startAfterDocument(lastMessage!)
        .limit(20)
        .get();

    if (newMessages.docs.isNotEmpty) {
      lastMessage = newMessages.docs.last;
    }
    return newMessages.docs;
  }

  Future<bool> isUserBlocked(String userId) async {
    try {
      final currentUserId = auth.currentUser?.uid;
      if (currentUserId == null) return false;

      final userDoc = await firestore
          .collection('users')
          .doc(currentUserId)
          .get();
      final blockedUsers = List<String>.from(userDoc['blockedUsers'] ?? []);
      return blockedUsers.contains(userId);
    } catch (e) {
      return false;
    }
  }

  // Add this to your ChatController
  // Future<void> checkAndSendBlockNotification(String chatRoomId, String blockedUserId) async {
  //   try {
  //     final chatDoc = await firestore.collection('chats').doc(chatRoomId).get();
  //     if (chatDoc.exists && chatDoc.data()?['isBlocked'] == true) {
  //       final blockedBy = chatDoc.data()?['blockedBy'];
  //       final currentUser = auth.currentUser;
  //
  //       if (currentUser != null) {
  //         if (blockedBy == currentUser.uid) {
  //           // This is the blocker
  //           await sendMessage(
  //             chatRoomId: chatRoomId,
  //             senderName: "System",
  //             messageText: "You blocked this user",
  //             isGroup: false,
  //             isSystemMessage: true,
  //           );
  //         } else if (blockedUserId == currentUser.uid) {
  //           // This is the blocked user
  //           final blockerDoc = await firestore.collection('users').doc(blockedBy).get();
  //           final blockerName = blockerDoc.data()?['name'] ?? 'a user';
  //
  //           await sendMessage(
  //             chatRoomId: chatRoomId,
  //             senderName: "System",
  //             messageText: "You've been blocked by $blockerName",
  //             isGroup: false,
  //             isSystemMessage: true,
  //           );
  //         }
  //       }
  //     }
  //   } catch (e) {
  //     _logger.e('Error checking block status', error: e);
  //   }
  // }

  // Call this when opening a chat
  //   Future<void> onChatOpen(String chatRoomId, String otherUserId) async {
  //     await checkAndSendBlockNotification(chatRoomId, otherUserId);
  //   }

  // Add this method to save FCM token
  Future<void> saveFCMToken() async {
    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token == null || currentUserId.isEmpty) return;

      await firestore.collection('users').doc(currentUserId).update({
        'fcmToken': token, // Single token (optional)
        'fcmTokens': FieldValue.arrayUnion([token]), // Array of tokens
        'lastActive': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Failed to save FCM token: $e');
      // Add delay before retry to prevent spamming
      await Future.delayed(Duration(seconds: 2));
      await saveFCMToken(); // Recursive retry
    }
  }

  // Future<void> setupFCM() async {
  //   await NotificationService.initialize();
  //   await saveFCMToken();
  //
  //   // Correct way to handle token refresh
  //   FirebaseMessaging.instance.onTokenRefresh.listen((newToken) async {
  //     await saveFCMToken();
  //   });
  // }

  Future<void> sendMessage({
    required String chatRoomId,
    String? receiverId,
    required String senderName,
    String? messageText,
    String? mediaUrl,
    String? mediaType,
    String? thumbnailUrl,
    String? fileName,
    bool isGroup = false,
    bool isSystemMessage = false,
    String? groupName,
  }) async {
    if ((messageText?.trim().isEmpty ?? true) && (mediaUrl?.isEmpty ?? true))
      return;

    if (!isGroup && receiverId != null) {
      final blocked = await isUserBlocked(receiverId);
      if (blocked) {
        _showError('You cannot message this user as you have blocked them');
        return;
      }
    }

    if (isGroup) {
      final groupDoc = await firestore
          .collection('chats')
          .doc(chatRoomId)
          .get();
      if (!groupDoc.exists) {
        _showError('This group no longer exists');
        return;
      }

      final members = List<String>.from(groupDoc['members'] ?? []);
      if (!members.contains(currentUserId)) {
        _showError('You are no longer a member of this group');
        return;
      }
    }

    isSending.value = true;
    final messageId = uuid.v4();

    try {
      final currentUserData = await getUserData(currentUserId);
      final actualSenderName = currentUserData['name'] ?? 'Unknown User';

      if (!isSystemMessage) {
        await _sendNotification(
          chatRoomId: chatRoomId,
          receiverId: receiverId,
          senderName: actualSenderName,
          messageText: messageText,
          mediaType: mediaType,
          isGroup: isGroup,
          groupName: groupName,
        );
      }

      // Save the message
      await firestore
          .collection("chats")
          .doc(chatRoomId)
          .collection("messages")
          .doc(messageId)
          .set({
            "sendBy": actualSenderName,
            "messageID": messageId,
            "senderId": currentUserId,
            if (!isGroup && receiverId != null) "receiverId": receiverId,
            "message": messageText ?? '',
            "mediaUrl": mediaUrl ?? '',
            "mediaType": mediaType ?? '',
            "thumbnailUrl": thumbnailUrl ?? '',
            "fileName": fileName ?? mediaUrl?.split('/').last ?? '',
            "timestamp": FieldValue.serverTimestamp(),
            "isGroup": isGroup,
            "isSystemMessage": isSystemMessage,
            "reactions": {}, // Initialize empty reactions map
          });

      // Update last message + time
      await _updateChatRoom(chatRoomId, messageText, mediaType, isGroup);

      // 🔁 Increment unread counters for all other users
      final chatDoc = await firestore.collection('chats').doc(chatRoomId).get();
      if (!chatDoc.exists) {
        _logger.w('Chat document $chatRoomId does not exist');
        return;
      }

      // Determine the participants field name
      String participantsField = 'members';
      if (!chatDoc.data()!.containsKey('members')) {
        participantsField = chatDoc.data()!.containsKey('participants')
            ? 'participants'
            : 'users';
      }

      final participants = List<String>.from(chatDoc[participantsField] ?? []);
      if (participants.isEmpty) {
        _logger.w('No participants found in chat $chatRoomId');
        return;
      }

      // Initialize unreadCounts if it doesn't exist
      final updates = <String, dynamic>{};
      for (String uid in participants) {
        if (uid != currentUserId) {
          updates['unreadCounts.$uid'] = FieldValue.increment(1);
        }
      }

      if (updates.isNotEmpty) {
        await firestore.collection('chats').doc(chatRoomId).update(updates);
      }

      messageController.clear();
      isMessageEmpty.value = true;
    } catch (e, stackTrace) {
      _logger.e('Failed to send message', error: e, stackTrace: stackTrace);
      final errorMessage = _getFirebaseError(e) ?? 'Unknown error occurred';
      _showError('Failed to send message: $errorMessage');
    } finally {
      isSending.value = false;
    }
  }

  /// Add and remove reaction
  Future<void> addReaction({
    required String chatRoomId,
    required String messageId,
    required String reaction,
  }) async {
    try {
      await firestore
          .collection('chats')
          .doc(chatRoomId)
          .collection('messages')
          .doc(messageId)
          .update({'reactions.$currentUserId': reaction});
    } catch (e) {
      _logger.e(
        'Failed to add reaction',
        error: e,
        stackTrace: StackTrace.current,
      );
      _showError('Failed to add reaction: ${_getFirebaseError(e)}');
    }
  }

  Future<void> removeReaction({
    required String chatRoomId,
    required String messageId,
  }) async {
    try {
      await firestore
          .collection('chats')
          .doc(chatRoomId)
          .collection('messages')
          .doc(messageId)
          .update({'reactions.$currentUserId': FieldValue.delete()});
    } catch (e) {
      _logger.e(
        'Failed to remove reaction',
        error: e,
        stackTrace: StackTrace.current,
      );
      _showError('Failed to remove reaction: ${_getFirebaseError(e)}');
    }
  }

  Future<void> toggleReaction({
    required String chatRoomId,
    required String messageId,
    required String reaction,
  }) async {
    try {
      final messageDoc = await firestore
          .collection('chats')
          .doc(chatRoomId)
          .collection('messages')
          .doc(messageId)
          .get();

      if (!messageDoc.exists) {
        throw Exception('Message not found');
      }

      final currentReaction = messageDoc.data()?['reactions']?[currentUserId];

      if (currentReaction == reaction) {
        // Remove reaction if it's the same
        await removeReaction(chatRoomId: chatRoomId, messageId: messageId);
      } else {
        // Add or change reaction
        await addReaction(
          chatRoomId: chatRoomId,
          messageId: messageId,
          reaction: reaction,
        );
      }
    } catch (e) {
      _logger.e(
        'Failed to toggle reaction',
        error: e,
        stackTrace: StackTrace.current,
      );
      _showError('Failed to update reaction: ${_getFirebaseError(e)}');
    }
  }

  Future<void> _sendNotification({
    required String chatRoomId,
    String? receiverId,
    required String senderName,
    String? messageText,
    String? mediaType,
    bool isGroup = false,
    String? groupName,
  }) async {
    try {
      // Retrieve FCM tokens
      final receiverDoc = isGroup
          ? await firestore.collection('chats').doc(chatRoomId).get()
          : await firestore.collection('users').doc(receiverId).get();

      List<String> fcmTokens = [];

      if (isGroup) {
        final members = List<String>.from(receiverDoc['members'] ?? []);
        members.removeWhere(
          (member) => member == currentUserId,
        ); // Exclude sender

        final users = await Future.wait(
          members.map((id) => firestore.collection('users').doc(id).get()),
        );

        for (var user in users) {
          if (user.exists) {
            final tokenData = user['fcmTokens'];
            if (tokenData is String && tokenData.isNotEmpty) {
              fcmTokens.add(tokenData);
            } else if (tokenData is List) {
              fcmTokens.addAll(
                List<String>.from(
                  tokenData.whereType<String>().where((t) => t.isNotEmpty),
                ),
              );
            }
          }
        }
      } else {
        if (receiverDoc.exists) {
          final tokenData = receiverDoc['fcmTokens'];
          if (tokenData is String && tokenData.isNotEmpty) {
            fcmTokens.add(tokenData);
          } else if (tokenData is List) {
            fcmTokens.addAll(
              List<String>.from(
                tokenData.whereType<String>().where((t) => t.isNotEmpty),
              ),
            );
          }
        }
      }

      fcmTokens = fcmTokens.where((token) => token.isNotEmpty).toList();

      if (fcmTokens.isEmpty) {
        _logger.w('No valid FCM tokens found for notification');
        return;
      }

      // Prepare notification content
      final notificationBody = mediaType == 'image'
          ? '📷 Sent an image'
          : mediaType == 'video'
          ? '🎬 Sent a video'
          : mediaType == 'file'
          ? '📄 Sent a file'
          : messageText ?? 'New message';

      // final notificationTitle = isGroup ? '$senderName in ${groupName ?? "Group"}' : senderName;
      final notificationTitle = isGroup
          ? (groupName ?? 'Group') // Use only group name as title
          : senderName; // Use sender name for private chat

      // Send notification to each token
      for (var token in fcmTokens) {
        await _callSendNotificationCloudFunction(
          token: token,
          title: notificationTitle,
          body: notificationBody,
          chatRoomId: chatRoomId,
          isGroup: isGroup,
          groupName: groupName,
        );
      }
    } catch (e) {
      _logger.e(
        'Failed to send notification',
        error: e,
        stackTrace: StackTrace.current,
      );
      _showError('Failed to send notification: $e');
    }
  }

  Future<void> _callSendNotificationCloudFunction({
    required String token,
    required String title,
    required String body,
    required String chatRoomId,
    bool isGroup = false,
    String? groupName,
  }) async {
    try {
      GetServerKey getServerKey = GetServerKey();
      String accessToken = await getServerKey.getServerKeyToken();
      const String projectId = 'semanow-e4fa5'; // Use your actual project ID

      if (accessToken.isEmpty) {
        throw Exception('FCM access token is empty');
      }

      final payload = {
        'message': {
          'token': token,
          'notification': {'title': title, 'body': body},
          'data': {
            'chatRoomId': chatRoomId,
            'isGroup': isGroup.toString(),
            if (isGroup && groupName != null) 'groupName': groupName,
            'senderId': currentUserId,
            'click_action': 'FLUTTER_NOTIFICATION_CLICK',
            'source': 'chat',
          },
          'android': {
            'notification': {
              'channel_id': 'pushnotificationapp',
              'sound': 'default',
            },
          },
          'apns': {
            'payload': {
              'aps': {'sound': 'default', 'mutable-content': 1},
            },
          },
        },
      };

      _logger.d('Sending notification payload: $payload');

      final response = await http.post(
        Uri.parse(
          'https://fcm.googleapis.com/v1/projects/$projectId/messages:send',
        ),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $accessToken',
        },
        body: jsonEncode(payload),
      );

      if (response.statusCode == 200) {
        _logger.i('Notification sent to token: $token');
      } else {
        _logger.e(
          'Failed to send notification: ${response.statusCode} - ${response.body}',
        );
        throw Exception('Failed to send notification: ${response.body}');
      }
    } catch (e) {
      _logger.e(
        'Notification send error',
        error: e,
        stackTrace: StackTrace.current,
      );
      _showError('Failed to send notification: $e');
    }
  }

  Future<void> deleteMessage({
    required String chatRoomId,
    required String messageId,
    bool isGroup = false,
  }) async {
    try {
      // Get the message first to check who sent it
      final messageDoc = await firestore
          .collection("chats")
          .doc(chatRoomId)
          .collection("messages")
          .doc(messageId)
          .get();

      if (!messageDoc.exists) {
        throw Exception('Message not found');
      }

      final messageData = messageDoc.data()!;
      final senderId = messageData['senderId'];

      // Only allow deletion if the current user is the sender or admin in a group
      if (senderId != currentUserId &&
          !(isGroup && await _isGroupAdmin(chatRoomId))) {
        throw Exception('You can only delete your own messages');
      }

      // Delete the message
      await firestore
          .collection("chats")
          .doc(chatRoomId)
          .collection("messages")
          .doc(messageId)
          .delete();

      // Delete associated media files from storage if they exist
      if (messageData['mediaUrl'] != null &&
          messageData['mediaUrl'].isNotEmpty) {
        try {
          final ref = storage.refFromURL(messageData['mediaUrl']);
          await ref.delete();

          if (messageData['thumbnailUrl'] != null &&
              messageData['thumbnailUrl'].isNotEmpty) {
            final thumbRef = storage.refFromURL(messageData['thumbnailUrl']);
            await thumbRef.delete();
          }
        } catch (e) {
          _logger.w('Failed to delete media files', error: e);
        }
      }

      // Update last message if needed
      await _updateLastMessageAfterDeletion(chatRoomId);
    } catch (e) {
      _showError('Failed to delete message: ${_getFirebaseError(e)}');
      rethrow;
    }
  }

  Future<bool> _isGroupAdmin(String chatRoomId) async {
    final groupDoc = await firestore.collection("chats").doc(chatRoomId).get();
    return groupDoc.exists && groupDoc['admin'] == currentUserId;
  }

  Future<void> _updateLastMessageAfterDeletion(String chatRoomId) async {
    final messages = await firestore
        .collection("chats")
        .doc(chatRoomId)
        .collection("messages")
        .orderBy("timestamp", descending: true)
        .limit(1)
        .get();

    if (messages.docs.isEmpty) {
      // No messages left
      await firestore.collection("chats").doc(chatRoomId).update({
        "lastMessage": "",
        "lastMessageTime": FieldValue.serverTimestamp(),
      });
    } else {
      final lastMessage = messages.docs.first.data();
      await firestore.collection("chats").doc(chatRoomId).update({
        "lastMessage":
            lastMessage['message'] ??
            (lastMessage['mediaType'] == 'image'
                ? '📷 Image'
                : lastMessage['mediaType'] == 'video'
                ? '🎬 Video'
                : lastMessage['mediaType'] == 'file'
                ? '📄 File'
                : 'Media'),
        "lastMessageTime": lastMessage['timestamp'],
      });
    }
  }

  Future<String> createGroupChat({
    // Change return type to Future<String>
    required String groupName,
    required List<String> memberIds,
    File? groupImage,
  }) async {
    try {
      isSending.value = true;
      final chatRoomId = firestore.collection('chats').doc().id;
      final members = [...memberIds, currentUserId];

      String? imageUrl;
      if (groupImage != null) {
        imageUrl = await uploadGroupAvatar(chatRoomId, groupImage);
      }

      await firestore.collection('chats').doc(chatRoomId).set({
        'isGroup': true,
        'groupName': groupName,
        'members': members,
        'admin': currentUserId,
        if (imageUrl != null) 'groupAvatar': imageUrl,
        'createdAt': FieldValue.serverTimestamp(),
        'lastMessage': "Group created",
        'lastMessageTime': FieldValue.serverTimestamp(),
      });

      // Send welcome message
      await sendMessage(
        chatRoomId: chatRoomId,
        senderName: "System",
        messageText: "Group '$groupName' was created",
        isGroup: true,
        isSystemMessage: true,
      );

      return chatRoomId; // Return the created group ID
    } catch (e) {
      _showError('Failed to create group: ${_getFirebaseError(e)}');
      rethrow; // Re-throw to handle in the calling code
    } finally {
      isSending.value = false;
    }
  }

  Future<void> addMembersToGroup(
    String chatRoomId,
    List<String> newMemberIds,
  ) async {
    try {
      await firestore.collection("chats").doc(chatRoomId).update({
        "members": FieldValue.arrayUnion(newMemberIds),
      });

      final members = await getGroupMembers(chatRoomId);
      final admin = await getGroupAdmin(chatRoomId);

      for (final newMemberId in newMemberIds) {
        final user = await getUserData(newMemberId);
        await sendMessage(
          chatRoomId: chatRoomId,
          senderName: "System",
          messageText: "${user['name']} was added by ${admin['name']}",
          isGroup: true,
          isSystemMessage: true,
        );
      }
    } catch (e) {
      _showError('Failed to add members: ${_getFirebaseError(e)}');
    }
  }

  Future<void> removeMemberFromGroup(String chatRoomId, String memberId) async {
    try {
      await firestore.collection("chats").doc(chatRoomId).update({
        "members": FieldValue.arrayRemove([memberId]),
      });

      final admin = await getGroupAdmin(chatRoomId);
      final user = await getUserData(memberId);
      await sendMessage(
        chatRoomId: chatRoomId,
        senderName: "System",
        messageText: "${user['name']} was removed by ${admin['name']}",
        isGroup: true,
        isSystemMessage: true,
      );

      // If removed member was admin, assign new admin
      final currentAdmin = await getGroupAdmin(chatRoomId);
      if (currentAdmin['id'] == memberId) {
        final members = await getGroupMembers(chatRoomId);
        if (members.isNotEmpty) {
          await changeGroupAdmin(chatRoomId, members.first['id']);
        }
      }
    } catch (e) {
      _showError('Failed to remove member: ${_getFirebaseError(e)}');
    }
  }

  Future<List<Map<String, dynamic>>> getAllUsers() async {
    try {
      final snapshot = await firestore.collection('users').get();
      return snapshot.docs.map((doc) {
        return {
          'id': doc.id,
          'name': doc['name'] ?? 'Unknown',
          'avatar': doc['profileImage'] ?? '',
          'isBlocked': doc['isBlocked'] ?? false,
        };
      }).toList();
    } catch (e) {
      _logger.e('Error getting all users', error: e);
      return [];
    }
  }

  Future<void> changeGroupAdmin(String chatRoomId, String newAdminId) async {
    try {
      await firestore.collection("chats").doc(chatRoomId).update({
        "admin": newAdminId,
      });

      final newAdmin = await getUserData(newAdminId);
      await sendMessage(
        chatRoomId: chatRoomId,
        senderName: "System",
        messageText: "${newAdmin['name']} is now admin",
        isGroup: true,
        isSystemMessage: true,
      );
    } catch (e) {
      _showError('Failed to change admin: ${_getFirebaseError(e)}');
    }
  }

  Future<void> updateGroupInfo(
    String chatRoomId, {
    String? newName,
    String? newAvatarUrl,
  }) async {
    try {
      final updates = <String, dynamic>{};
      if (newName != null) updates['groupName'] = newName;
      if (newAvatarUrl != null) updates['groupAvatar'] = newAvatarUrl;

      await firestore.collection("chats").doc(chatRoomId).update(updates);

      final updater = await getUserData(currentUserId);
      final action = newName != null
          ? "changed group name to '$newName'"
          : "updated group photo";

      await sendMessage(
        chatRoomId: chatRoomId,
        senderName: "System",
        messageText: "${updater['name']} $action",
        isGroup: true,
        isSystemMessage: true,
      );
    } catch (e) {
      _showError('Failed to update group: ${_getFirebaseError(e)}');
    }
  }

  Future<void> leaveGroup(String chatRoomId) async {
    try {
      isSending.value = true;
      final currentUser = auth.currentUser?.uid;

      if (currentUser == null) {
        throw Exception('User not authenticated');
      }

      // Use batch write for atomic operations
      final batch = firestore.batch();
      final groupRef = firestore.collection('chats').doc(chatRoomId);

      // Get fresh data
      final groupDoc = await groupRef.get(GetOptions(source: Source.server));

      if (!groupDoc.exists) {
        throw Exception('Group not found');
      }

      final members = List<String>.from(groupDoc['members'] ?? []);
      if (!members.contains(currentUser)) {
        // Already left
        await clearGroupCache(chatRoomId);
        return;
      }

      // Remove user from members
      batch.update(groupRef, {
        'members': FieldValue.arrayRemove([currentUser]),
        'lastMessageTime': FieldValue.serverTimestamp(),
      });

      // Handle admin transfer if needed
      if (groupDoc['admin'] == currentUser && members.length > 1) {
        final newAdmin = members.firstWhere((id) => id != currentUser);
        batch.update(groupRef, {'admin': newAdmin});
      }

      // Commit all changes atomically
      await batch.commit();

      // Verify removal
      final verificationDoc = await groupRef.get();
      final updatedMembers = List<String>.from(
        verificationDoc['members'] ?? [],
      );

      if (updatedMembers.contains(currentUser)) {
        throw Exception('Failed to remove user from group members');
      }

      // Clear all local data
      await clearGroupCache(chatRoomId);
      await Hive.box('user_groups').delete(chatRoomId);

      // Send leave notification
      if (verificationDoc.exists && updatedMembers.isNotEmpty) {
        final user = await getUserData(currentUser);
        await sendMessage(
          chatRoomId: chatRoomId,
          senderName: "System",
          messageText: "${user['name']} left the group",
          isGroup: true,
          isSystemMessage: true,
        );
      }
    } catch (e) {
      _logger.e('Leave group error', error: e, stackTrace: StackTrace.current);
      rethrow;
    } finally {
      isSending.value = false;
    }
  }

  Future<void> clearGroupCache(String chatRoomId) async {
    try {
      // Clear any cached messages for this group
      final box = await Hive.openBox('group_$chatRoomId');
      await box.clear();
      await box.close();

      // Clear from recent chats if cached
      final recentChatsBox = await Hive.openBox('recent_chats');
      recentChatsBox.delete(chatRoomId);
      await recentChatsBox.close();
    } catch (e) {
      _logger.w('Error clearing group cache', error: e);
    }
  }

  /* ---------------------------- Group Helpers ---------------------------- */

  Future<List<Map<String, dynamic>>> getGroupMembers(String chatRoomId) async {
    try {
      final groupDoc = await firestore
          .collection("chats")
          .doc(chatRoomId)
          .get();

      if (!groupDoc.exists) {
        throw Exception('Group not found');
      }

      final memberIds = List<String>.from(groupDoc['members'] ?? []);
      final members = <Map<String, dynamic>>[];

      // Parallel fetching of user data
      final userFutures = memberIds.map((id) => getUserData(id));
      final userResults = await Future.wait(userFutures);

      // Filter out deleted users if needed
      members.addAll(
        userResults.where((user) => !(user['isDeleted'] ?? false)),
      );

      return members;
    } catch (e) {
      _logger.e(
        'Error getting group members for $chatRoomId',
        error: e,
        stackTrace: StackTrace.current,
      );
      rethrow;
    }
  }

  Future<Map<String, dynamic>> getGroupAdmin(String chatRoomId) async {
    try {
      final doc = await firestore.collection("chats").doc(chatRoomId).get();

      if (!doc.exists) {
        throw Exception('Group not found');
      }

      final adminId = doc['admin'];
      if (adminId == null) {
        throw Exception('No admin found for group');
      }

      return await getUserData(adminId);
    } catch (e) {
      _logger.e(
        'Error getting group admin for $chatRoomId',
        error: e,
        stackTrace: StackTrace.current,
      );
      rethrow;
    }
  }

  Future<String> uploadGroupAvatar(String chatRoomId, File imageFile) async {
    try {
      final ref = storage.ref('group_avatars/$chatRoomId/avatar');
      final task = ref.putFile(imageFile);

      final snapshot = await task;
      return await snapshot.ref.getDownloadURL();
    } catch (e) {
      _showError('Failed to upload avatar: ${_getFirebaseError(e)}');
      rethrow;
    }
  }

  /* ---------------------------- User Helpers ---------------------------- */

  Future<Map<String, dynamic>> getUserData(String userId) async {
    try {
      final doc = await firestore.collection("users").doc(userId).get();

      if (!doc.exists) {
        _logger.w('User document not found: $userId');
        await _cleanupOrphanedUser(userId); // Cleanup orphaned user references
        return {
          'id': userId,
          'name': 'Deleted User',
          'avatar': '',
          'isDeleted': true,
        };
      }

      return {
        'id': userId,
        'name': doc['name'] ?? 'Unknown User',
        'avatar': doc['profileImage'] ?? '',
        'isDeleted': false,
      };
    } catch (e) {
      _logger.e(
        'Error fetching user data: $e',
        error: e,
        stackTrace: StackTrace.current,
      );
      return {
        'id': userId,
        'name': 'Error Loading User',
        'avatar': '',
        'isDeleted': false,
      };
    }
  }

  Future<void> handleUserDeletion(String userId) async {
    try {
      _logger.i('Starting cleanup for deleted user: $userId');

      // 1. Remove user from all groups
      final groupsQuery = await firestore
          .collection('chats')
          .where('members', arrayContains: userId)
          .get();

      final batch = firestore.batch();

      for (final group in groupsQuery.docs) {
        batch.update(group.reference, {
          'members': FieldValue.arrayRemove([userId]),
        });

        // Notify group about user removal
        await sendMessage(
          chatRoomId: group.id,
          senderName: "System",
          messageText: "A member was removed (account deleted)",
          isGroup: true,
          isSystemMessage: true,
        );
      }

      await batch.commit();
      _logger.i(
        'Successfully removed user $userId from ${groupsQuery.docs.length} groups',
      );

      // 2. Cleanup any other user references as needed
      // ... add additional cleanup logic here ...
    } catch (e) {
      _logger.e(
        'Failed to cleanup deleted user $userId',
        error: e,
        stackTrace: StackTrace.current,
      );
      rethrow;
    }
  }

  // Automatically cleanup orphaned user references
  Future<void> _cleanupOrphanedUser(String userId) async {
    try {
      _logger.w('Cleaning up orphaned user references: $userId');

      final groupsQuery = await firestore
          .collection('chats')
          .where('members', arrayContains: userId)
          .get();

      if (groupsQuery.docs.isNotEmpty) {
        final batch = firestore.batch();

        for (final group in groupsQuery.docs) {
          batch.update(group.reference, {
            'members': FieldValue.arrayRemove([userId]),
          });
        }

        await batch.commit();
        _logger.w(
          'Removed orphaned user $userId from ${groupsQuery.docs.length} groups',
        );
      }
    } catch (e) {
      _logger.e(
        'Orphaned user cleanup failed for $userId',
        error: e,
        stackTrace: StackTrace.current,
      );
    }
  }

  /* ----------------------------- File Handling ----------------------------- */

  Future<void> pickImage(
    String chatRoomId,
    String? receiverId, // Made nullable
    String senderName, {
    bool isGroup = false, // Added isGroup parameter
  }) async {
    try {
      final pickedFile = await imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1920,
      );

      if (pickedFile != null) {
        await _uploadMedia(
          chatRoomId: chatRoomId,
          receiverId: receiverId,
          senderName: senderName,
          filePath: pickedFile.path,
          mediaType: 'image',
          isGroup: isGroup, // Pass through
        );
      }
    } catch (e) {
      _showError('Image selection failed: ${_getPlatformError(e)}');
    }
  }

  Future<void> pickVideo(
    String chatRoomId,
    String? receiverId, // Made nullable
    String senderName, {
    bool isGroup = false, // Added isGroup parameter
  }) async {
    try {
      final pickedFile = await imagePicker.pickVideo(
        source: ImageSource.gallery,
        maxDuration: Duration(minutes: 5),
      );

      if (pickedFile != null) {
        await _uploadMedia(
          chatRoomId: chatRoomId,
          receiverId: receiverId,
          senderName: senderName,
          filePath: pickedFile.path,
          mediaType: 'video',
          isGroup: isGroup, // Pass through
        );
      }
    } catch (e) {
      _showError('Video selection failed: ${_getPlatformError(e)}');
    }
  }

  Future<void> pickFile(
    String chatRoomId,
    String? receiverId, // Made nullable
    String senderName, {
    bool isGroup = false, // Added isGroup parameter
  }) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        allowMultiple: false,
        type: FileType.any,
        withData: false,
      );

      if (result != null && result.files.single.path != null) {
        await _uploadMedia(
          chatRoomId: chatRoomId,
          receiverId: receiverId,
          senderName: senderName,
          filePath: result.files.single.path!,
          mediaType: 'file',
          fileName: result.files.single.name,
          isGroup: isGroup, // Pass through
        );
      }
    } catch (e) {
      _showError('File selection failed: ${_getPlatformError(e)}');
    }
  }

  /* ----------------------------- Core Upload Logic ----------------------------- */

  Future<void> _uploadMedia({
    required String chatRoomId,
    String? receiverId, // Made nullable
    required String senderName,
    required String filePath,
    required String mediaType,
    bool isGroup = false, // Added isGroup parameter
    String? fileName,
  }) async {
    isSending.value = true;
    uploadProgress.value = 0.0;

    final file = File(filePath);
    final fileId = uuid.v4();
    fileName ??= file.path.split('/').last;
    final mimeType = lookupMimeType(filePath);

    // Validate file
    if (!await _validateFile(file, mediaType, mimeType)) return;

    try {
      // Generate thumbnail if video
      String? thumbnailUrl;
      if (mediaType == 'video') {
        final thumbnailPath = await _generateVideoThumbnail(filePath);
        if (thumbnailPath != null) {
          thumbnailUrl = await _uploadThumbnail(thumbnailPath, fileId);
        }
      }

      // Upload main file
      final downloadUrl = await _uploadFile(
        file: file,
        fileId: fileId,
        fileName: fileName,
        mediaType: mediaType,
      );

      // Send message with media
      await sendMessage(
        chatRoomId: chatRoomId,
        receiverId: receiverId,
        senderName: senderName,
        mediaUrl: downloadUrl,
        mediaType: mediaType,
        thumbnailUrl: thumbnailUrl,
        fileName: fileName,
        isGroup: isGroup, // Pass through
      );

      // Cache successful upload
      if (mediaType != 'file') {
        await cacheMedia(downloadUrl);
      }
    } catch (e) {
      _showError('Upload failed: ${_getFirebaseError(e)}');
    } finally {
      isSending.value = false;
      uploadProgress.value = 0.0;
      currentUploadTask = null;
    }
  }

  Future<String> _uploadFile({
    required File file,
    required String fileId,
    required String fileName,
    required String mediaType,
  }) async {
    final ref = storage.ref('chat_media/$fileId/$fileName');
    currentUploadTask = ref.putFile(
      file,
      SettableMetadata(contentType: _getContentType(mediaType, fileName)),
    );

    currentUploadTask!.snapshotEvents.listen((taskSnapshot) {
      uploadProgress.value =
          taskSnapshot.bytesTransferred / taskSnapshot.totalBytes;
    });

    final snapshot = await currentUploadTask!;
    return await snapshot.ref.getDownloadURL();
  }

  Future<String?> _uploadThumbnail(String thumbnailPath, String fileId) async {
    final thumbFile = File(thumbnailPath);
    final ref = storage.ref('chat_media/$fileId/thumbnail.png');
    final task = ref.putFile(thumbFile);
    final snapshot = await task;
    return await snapshot.ref.getDownloadURL();
  }

  /* --------------------------- Helper Methods --------------------------- */

  Future<bool> _validateFile(
    File file,
    String mediaType,
    String? mimeType,
  ) async {
    // Existence check
    if (!await file.exists()) {
      _showError('Selected file no longer exists');
      return false;
    }

    // Size check (25MB limit)
    final size = await file.length();
    if (size > 25 * 1024 * 1024) {
      _showError('File too large (max 25MB)');
      return false;
    }

    // Type validation
    if (mediaType == 'image' && !_isImage(mimeType)) {
      _showError('Invalid image format');
      return false;
    }

    if (mediaType == 'video' && !_isVideo(mimeType)) {
      _showError('Invalid video format');
      return false;
    }

    return true;
  }

  bool _isImage(String? mime) => mime?.startsWith('image/') ?? false;
  bool _isVideo(String? mime) => mime?.startsWith('video/') ?? false;

  String? _getContentType(String mediaType, String fileName) {
    switch (mediaType) {
      case 'image':
        return 'image/${fileName.split('.').last}';
      case 'video':
        return 'video/${fileName.split('.').last}';
      default:
        return lookupMimeType(fileName);
    }
  }

  Future<String?> _generateVideoThumbnail(String videoPath) async {
    try {
      return await VideoThumbnail.thumbnailFile(
        video: videoPath,
        thumbnailPath: (await getTemporaryDirectory()).path,
        imageFormat: ImageFormat.PNG,
        maxWidth: 200,
        quality: 50,
      );
    } catch (e) {
      debugPrint('Thumbnail generation failed: $e');
      return null;
    }
  }

  Future<void> _updateChatRoom(
    String chatRoomId,
    String? messageText,
    String? mediaType,
    bool isGroup,
  ) async {
    String lastMessageText =
        messageText ??
        (mediaType == 'image'
            ? '📷 Image'
            : mediaType == 'video'
            ? '🎬 Video'
            : mediaType == 'file'
            ? '📄 File'
            : 'Media');

    await firestore.collection("chats").doc(chatRoomId).set(
      {
        "lastMessage": lastMessageText,
        "lastMessageTime": FieldValue.serverTimestamp(),
        if (!isGroup) "users": FieldValue.arrayUnion([currentUserId]),
        if (isGroup) "members": FieldValue.arrayUnion([currentUserId]),
      },
      SetOptions(merge: true),
    ); // Important: merge to not overwrite existing fields
  }

  /* --------------------------- Cache Management --------------------------- */

  Future<void> cacheMedia(String mediaUrl) async {
    try {
      final box = await Hive.openBox<String>('media_cache');
      await box.put(mediaUrl, mediaUrl);
    } catch (e) {
      debugPrint('Media cache failed: $e');
    }
  }

  // Download media (images/videos) to device
  Future<bool> downloadMedia(String url, String type, String fileName) async {
    try {
      // Request storage permission
      if (Platform.isAndroid) {
        final status = await Permission.storage.request();
        if (!status.isGranted) return false;

        // For Android 10+, request manage external storage
        if (await Permission.manageExternalStorage.isDenied) {
          await Permission.manageExternalStorage.request();
        }
      }

      Directory directory;

      // For videos, use the Movies directory to make them appear in gallery
      if (type == 'video') {
        if (Platform.isAndroid) {
          directory = Directory(
            '/storage/emulated/0/Movies/$downloadFolderName',
          );
        } else {
          directory = await getApplicationDocumentsDirectory();
        }
      } else {
        directory = await _getDownloadDirectory();
      }

      if (!await directory.exists()) {
        await directory.create(recursive: true);
      }

      final file = File('${directory.path}/$fileName');

      // Check if file exists
      if (await file.exists()) return true;

      // Download with progress tracking
      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        await file.writeAsBytes(response.bodyBytes);

        // For Android, notify media scanner about the new file
        if (Platform.isAndroid) {
          final path = file.path;
          await MethodChannel('semanow_channel').invokeMethod('scanFile', {
            'path': path,
            'mimeType': type == 'video' ? 'video/*' : 'image/*',
          });
        }

        return true;
      }
      return false;
    } catch (e) {
      debugPrint('Download error: $e');
      return false;
    }
  }

  // Download and open files (PDF, DOCX, etc.)
  Future<void> downloadAndOpenFile(String url, String fileName) async {
    try {
      final directory = await _getDownloadDirectory();
      final file = File('${directory.path}/$fileName');

      // Download if not exists
      if (!await file.exists()) {
        final response = await HttpClient().getUrl(Uri.parse(url));
        final request = await response.close();
        await request.pipe(file.openWrite());
      }

      // Open file
      if (await file.exists()) {
        await OpenFile.open(file.path);
      } else {
        // _showError(ChatError.uploadFailed, 'File not found after download');
      }
    } catch (e) {
      // _showError(ChatError.uploadFailed, 'Cannot open file: ${e.toString()}');
    }
  }

  // Helper: Get downloads directory
  Future<Directory> _getDownloadDirectory() async {
    final directory = Platform.isAndroid
        ? Directory('/storage/emulated/0/Download/$downloadFolderName')
        : await getApplicationDocumentsDirectory();

    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }
    return directory;
  }

  String? getCachedMedia(String mediaUrl) {
    try {
      final box = Hive.box<String>('media_cache');
      return box.get(mediaUrl);
    } catch (e) {
      debugPrint('Media retrieval failed: $e');
      return null;
    }
  }

  /* --------------------------- Error Handling --------------------------- */

  void _showError(String message) {
    Get.snackbar(
      'Error',
      message,
      backgroundColor: Colors.red[800],
      colorText: Colors.white,
      snackPosition: SnackPosition.BOTTOM,
      duration: Duration(seconds: 3),
    );
  }

  String _getFirebaseError(dynamic error) {
    if (error is FirebaseException) {
      switch (error.code) {
        case 'canceled':
          return 'Operation canceled';
        case 'unauthorized':
          return 'Permission denied';
        case 'unavailable':
          return 'Network error';
        default:
          return 'Server error';
      }
    }
    return 'Unknown error';
  }

  String _getPlatformError(dynamic error) {
    if (error is PlatformException) {
      return error.message ?? 'Platform error';
    }
    return 'Operation failed';
  }

  /* --------------------------- Cleanup --------------------------- */

  void cancelUpload() {
    currentUploadTask?.cancel();
    isSending.value = false;
    uploadProgress.value = 0.0;
    debugPrint("Upload canceled");
  }

  @override
  void onClose() {
    messageController.dispose();
    Hive.box('media_cache').close();
    super.onClose();
  }
}
