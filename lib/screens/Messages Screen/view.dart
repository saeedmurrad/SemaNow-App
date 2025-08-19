import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../controllers/Chat Conroller/controller.dart';
import '../../utilis/colors.dart';
import 'Full Screen Image Viewer/view.dart';
import 'Group Info Screen/view.dart';
import 'Video Player Screen/view.dart';

class MessageScreen extends StatefulWidget {
  final String chatRoomId;
  final String name;
  final String avatar;
  final String userID;
  final bool isGroup;
  final String? adminId;

  MessageScreen({
    Key? key,
    required this.chatRoomId,
    required this.name,
    required this.avatar,
    required this.userID,
    this.isGroup = false,
    this.adminId,
  }) : super(key: key);

  @override
  State<MessageScreen> createState() => _MessageScreenState();
}

class _MessageScreenState extends State<MessageScreen> {
  final ChatController chatController = Get.put(ChatController());
  final FirebaseAuth auth = FirebaseAuth.instance;

  bool _isBlocked = false;
  bool _isBlockedByOther = false;
  bool _isMember = true;
  StreamSubscription<DocumentSnapshot>? _groupSubscription;
  StreamSubscription<DocumentSnapshot>? _currentUserSubscription;
  StreamSubscription<DocumentSnapshot>? _peerUserSubscription;

  @override
  void initState() {
    super.initState();
    _initializeChat();
  }

  void _initializeChat() async {
    if (widget.isGroup) {
      _checkInitialMembership();
      _setupGroupListener();
    } else {
      await _checkBlockStatus();
      _setupBlockListeners();
    }
  }

  Future<void> _checkBlockStatus() async {
    final currentUserId = auth.currentUser?.uid;
    if (currentUserId == null) return;

    try {
      final currentUserDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(currentUserId)
          .get();

      final peerUserDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.userID)
          .get();

      if (mounted) {
        setState(() {
          _isBlocked = List<String>.from(
            currentUserDoc['blockedUsers'] ?? [],
          ).contains(widget.userID);
          _isBlockedByOther = List<String>.from(
            peerUserDoc['blockedUsers'] ?? [],
          ).contains(currentUserId);
        });
      }
    } catch (e) {
      debugPrint('Error checking block status: $e');
    }
  }

  void _setupBlockListeners() {
    final currentUserId = auth.currentUser?.uid;
    if (currentUserId == null) return;

    // Listener for current user's block list changes
    _currentUserSubscription = FirebaseFirestore.instance
        .collection('users')
        .doc(currentUserId)
        .snapshots()
        .listen((snapshot) {
          if (!snapshot.exists) return;
          if (mounted) {
            setState(() {
              _isBlocked = List<String>.from(
                snapshot['blockedUsers'] ?? [],
              ).contains(widget.userID);
            });
          }
        });

    // Listener for peer user's block list changes
    _peerUserSubscription = FirebaseFirestore.instance
        .collection('users')
        .doc(widget.userID)
        .snapshots()
        .listen((snapshot) {
          if (!snapshot.exists) return;
          if (mounted) {
            setState(() {
              _isBlockedByOther = List<String>.from(
                snapshot['blockedUsers'] ?? [],
              ).contains(currentUserId);
            });
          }
        });
  }

  void _setupGroupListener() {
    _groupSubscription = FirebaseFirestore.instance
        .collection('chats')
        .doc(widget.chatRoomId)
        .snapshots()
        .listen((snapshot) {
          if (!snapshot.exists) {
            _handleGroupExit();
            return;
          }

          final members = List<String>.from(snapshot['members'] ?? []);
          if (mounted) {
            setState(() {
              _isMember = members.contains(chatController.currentUserId);
            });
          }

          if (!_isMember) {
            _handleGroupExit();
          }
        });
  }

  Future<void> _checkInitialMembership() async {
    final groupDoc = await FirebaseFirestore.instance
        .collection('chats')
        .doc(widget.chatRoomId)
        .get();

    if (!groupDoc.exists) {
      _handleGroupExit();
      return;
    }

    final members = List<String>.from(groupDoc['members'] ?? []);
    if (!members.contains(chatController.currentUserId)) {
      _handleGroupExit();
    }
  }

  void _handleGroupExit() {
    if (mounted) {
      setState(() {
        _isMember = false;
      });
      Get.snackbar(
        'Info',
        'You are no longer a member of this group',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  void _showBlockConfirmationDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: Colors.white,
          title: Text(
            "Block User",
            style: GoogleFonts.poppins(fontWeight: FontWeight.w500),
          ),
          content: Text(
            "Are you sure you want to block ${widget.name}? You won't be able to message each other.",
            style: GoogleFonts.poppins(
              // fontWeight: FontWeight.w500,
            ),
          ),
          actions: [
            TextButton(
              child: Text("Cancel"),
              onPressed: () => Navigator.of(context).pop(),
            ),
            TextButton(
              child: Text("Block", style: TextStyle(color: Colors.red)),
              onPressed: () {
                Navigator.of(context).pop();
                _blockUser();
              },
            ),
          ],
        );
      },
    );
  }

  Future<void> _blockUser() async {
    try {
      final currentUserId = auth.currentUser?.uid;
      if (currentUserId == null) return;

      await FirebaseFirestore.instance
          .collection('users')
          .doc(currentUserId)
          .update({
            'blockedUsers': FieldValue.arrayUnion([widget.userID]),
          });

      if (mounted) {
        setState(() {
          _isBlocked = true;
        });
      }

      Get.snackbar(
        'User Blocked',
        'You have blocked ${widget.name}. Messaging has been disabled.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.green,
        colorText: Colors.white,
        duration: Duration(seconds: 3),
      );
    } catch (e) {
      Get.snackbar(
        'Error',
        'Failed to block user: ${e.toString()}',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }

  Future<void> _unblockUser() async {
    try {
      final currentUserId = auth.currentUser?.uid;
      if (currentUserId == null) return;

      await FirebaseFirestore.instance
          .collection('users')
          .doc(currentUserId)
          .update({
            'blockedUsers': FieldValue.arrayRemove([widget.userID]),
          });

      if (mounted) {
        setState(() {
          _isBlocked = false;
        });
      }

      Get.snackbar(
        'User Unblocked',
        'You have unblocked ${widget.name}. Messaging has been re-enabled.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.green,
        colorText: Colors.white,
        duration: Duration(seconds: 3),
      );
    } catch (e) {
      Get.snackbar(
        'Error',
        'Failed to unblock user: ${e.toString()}',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }

  void _showReportDialog(BuildContext context) {
    final reportController = TextEditingController();
    final isReportEmpty = true.obs; // Using GetX for reactive state management

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: Colors.white,
          title: Text(
            "Report User",
            style: GoogleFonts.poppins(fontWeight: FontWeight.w500),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                "Please describe the issue with ${widget.name}",
                style: GoogleFonts.poppins(fontWeight: FontWeight.w500),
              ),
              SizedBox(height: 16),
              TextField(
                controller: reportController,
                decoration: InputDecoration(
                  hintText: "Reason for reporting...",
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
                onChanged: (value) {
                  isReportEmpty.value = value.trim().isEmpty;
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              child: Text("Cancel"),
              onPressed: () => Navigator.of(context).pop(),
            ),
            Obx(
              () => TextButton(
                child: Text(
                  "Submit Report",
                  style: TextStyle(
                    color: isReportEmpty.value ? Colors.grey : Colors.red,
                  ),
                ),
                onPressed: isReportEmpty.value
                    ? null
                    : () {
                        Navigator.of(context).pop();
                        _reportUser(reportController.text.trim());
                      },
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _reportUser(String reason) async {
    try {
      final currentUserId = auth.currentUser?.uid;
      if (currentUserId == null) return;

      await FirebaseFirestore.instance.collection('reports').add({
        'reporterId': currentUserId,
        'reportedUserId': widget.userID,
        'reason': reason,
        'chatRoomId': widget.chatRoomId,
        'timestamp': FieldValue.serverTimestamp(),
        'status': 'pending',
      });

      Get.snackbar(
        'Report Submitted',
        'Thank you for your report. We will review it shortly.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.green,
        colorText: Colors.white,
      );
    } catch (e) {
      Get.snackbar(
        'Error',
        'Failed to submit report: ${e.toString()}',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }

  @override
  void dispose() {
    _groupSubscription?.cancel();
    _currentUserSubscription?.cancel();
    _peerUserSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: widget.name.isEmpty
            ? FutureBuilder<DocumentSnapshot>(
                future: widget.isGroup
                    ? FirebaseFirestore.instance
                          .collection('chats')
                          .doc(widget.chatRoomId)
                          .get()
                    : FirebaseFirestore.instance
                          .collection('users')
                          .doc(widget.userID)
                          .get(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return Text('Loading...');
                  }
                  final data = snapshot.data?.data() as Map<String, dynamic>?;
                  return Row(
                    children: [
                      CircleAvatar(
                        backgroundImage: NetworkImage(
                          data?['avatar'] ?? widget.avatar,
                        ),
                        radius: 18,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          data?['name'] ?? widget.name,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  );
                },
              )
            : Row(
                children: [
                  CircleAvatar(
                    backgroundImage: NetworkImage(widget.avatar),
                    radius: 18,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(widget.name, overflow: TextOverflow.ellipsis),
                  ),
                ],
              ),
        backgroundColor: AppColor.secondaryColor,
        elevation: 1,
        actions: [
          if (widget.isGroup)
            Padding(
              padding: EdgeInsets.only(right: 8),
              child: IconButton(
                icon: Icon(Icons.group, color: Colors.white),
                onPressed: () => Get.to(
                  () => GroupInfoScreen(
                    chatRoomId: widget.chatRoomId,
                    isAdmin: widget.adminId == chatController.currentUserId,
                  ),
                ),
              ),
            ),
          if (!widget.isGroup)
            Padding(
              padding: EdgeInsets.only(right: 8),
              child: PopupMenuButton<String>(
                color: Colors.white,
                icon: Icon(Icons.more_vert, color: Colors.white),
                offset: Offset(0, 40), // Adjust dropdown position
                onSelected: (value) {
                  if (value == 'block') {
                    _showBlockConfirmationDialog(context);
                  } else if (value == 'unblock') {
                    _unblockUser();
                  } else if (value == 'report') {
                    _showReportDialog(context);
                  }
                },
                itemBuilder: (BuildContext context) {
                  return [
                    if (!_isBlocked)
                      PopupMenuItem<String>(
                        value: 'block',
                        child: Text('Block User'),
                      ),
                    if (_isBlocked)
                      PopupMenuItem<String>(
                        value: 'unblock',
                        child: Text('Unblock User'),
                      ),
                    PopupMenuItem<String>(
                      value: 'report',
                      child: Text('Report User'),
                    ),
                  ];
                },
              ),
            ),
          Obx(
            () => chatController.isSending.value
                ? Padding(
                    padding: const EdgeInsets.only(right: 16.0),
                    child: Center(
                      child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  )
                : const SizedBox(width: 8),
          ), // Add spacing even when not loading
        ],
      ),
      body: Column(
        children: [
          Expanded(child: _buildMessageList()),
          _buildMessageInput(),
        ],
      ),
    );
  }

  Widget _buildMessageList() {
    if (_isBlocked || _isBlockedByOther) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Text(
            _isBlockedByOther
                ? 'You have been blocked by ${widget.name}'
                : 'You have blocked this user. Unblock to resume chat.',
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(fontSize: 16),
          ),
        ),
      );
    }

    if (widget.isGroup && !_isMember) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Text(
            'You are no longer a member of this group',
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(fontSize: 16),
          ),
        ),
      );
    }

    return StreamBuilder<List<DocumentSnapshot>>(
      stream: chatController.getMessages(widget.chatRoomId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(
            child: CircularProgressIndicator(color: AppColor.secondaryColor),
          );
        }

        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return Center(
            child: Text("Say Hi! 👋", style: GoogleFonts.poppins(fontSize: 18)),
          );
        }

        return ListView.builder(
          reverse: true,
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 10),
          itemCount: snapshot.data!.length,
          itemBuilder: (context, index) {
            final messageData =
                snapshot.data![index].data() as Map<String, dynamic>;
            return _buildMessageBubble(messageData, context);
          },
        );
      },
    );
  }

  Widget _buildMessageBubble(
    Map<String, dynamic> messageData,
    BuildContext context,
  ) {
    if (messageData["isSystemMessage"] == true) {
      return _buildSystemMessage(messageData);
    }

    final bool isMe = messageData["senderId"] == chatController.currentUserId;
    final bool isAdmin =
        widget.isGroup && widget.adminId == chatController.currentUserId;
    final bool canDelete = isMe || isAdmin;
    final String messageId = messageData["messageID"];
    final String messageTime = messageData["timestamp"] != null
        ? DateFormat('hh:mm a').format(messageData["timestamp"].toDate())
        : "Sending...";

    // Get reactions from message data
    final Map<String, dynamic> reactions = Map<String, dynamic>.from(
      messageData["reactions"] ?? {},
    );

    return GestureDetector(
      onLongPress: () {
        _showMessageOptions(context, messageId, reactions, canDelete);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
        child: Column(
          crossAxisAlignment: isMe
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isMe ? AppColor.secondaryColor : Colors.grey[200],
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(12),
                  topRight: const Radius.circular(12),
                  bottomLeft: Radius.circular(isMe ? 12 : 0),
                  bottomRight: Radius.circular(isMe ? 0 : 12),
                ),
                border: canDelete
                    ? Border.all(
                        color: isMe
                            ? Colors.white.withOpacity(0.3)
                            : Colors.grey.withOpacity(0.3),
                        width: 2,
                      )
                    : null,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (messageData["mediaUrl"] != null &&
                      messageData["mediaUrl"].isNotEmpty)
                    _buildMediaWidget(messageData, context),
                  if (messageData["message"] != null &&
                      messageData["message"].isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        messageData["message"],
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          color: isMe ? Colors.white : Colors.black87,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            // Reactions row (positioned below message bubble)
            if (reactions.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: _buildReactionsRow(reactions, isMe),
              ),
            // Message time and status
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    messageTime,
                    style: GoogleFonts.poppins(
                      fontSize: 10,
                      color: isMe ? Colors.white70 : Colors.black54,
                    ),
                  ),
                  if (isMe && messageData["status"] == "sent")
                    Icon(Icons.done, size: 14, color: Colors.white70),
                  if (isMe && messageData["status"] == "delivered")
                    Icon(Icons.done_all, size: 14, color: Colors.white70),
                  if (isMe && messageData["status"] == "read")
                    Icon(Icons.done_all, size: 14, color: Colors.blue),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showReactionOptions(
    BuildContext context,
    String messageId,
    Map<String, dynamic> currentReactions,
  ) {
    final currentUserId = chatController.currentUserId;
    final currentUserReaction = currentReactions[currentUserId];

    final reactions = ['❤️', '😂', '😮', '😢', '👍', '👎'];

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Add Reaction',
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              // Current reaction (if any)
              if (currentUserReaction != null)
                Column(
                  children: [
                    ListTile(
                      leading: Text(
                        currentUserReaction,
                        style: TextStyle(fontSize: 24),
                      ),
                      title: Text('Remove Reaction'),
                      onTap: () {
                        Navigator.pop(context);
                        _updateReaction(messageId, null);
                      },
                    ),
                    const Divider(),
                  ],
                ),
              // Reaction options
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 6,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                ),
                itemCount: reactions.length,
                itemBuilder: (context, index) {
                  return GestureDetector(
                    onTap: () {
                      Navigator.pop(context);
                      _updateReaction(messageId, reactions[index]);
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.grey[200],
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Center(
                        child: Text(
                          reactions[index],
                          style: TextStyle(fontSize: 24),
                        ),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }

  // Update reaction message
  Future<void> _updateReaction(String messageId, String? reaction) async {
    try {
      final currentUserId = chatController.currentUserId;
      if (currentUserId == null) return;

      final messageRef = FirebaseFirestore.instance
          .collection('chats')
          .doc(widget.chatRoomId)
          .collection('messages')
          .doc(messageId);

      if (reaction == null) {
        // Remove reaction
        await messageRef.update({
          'reactions.$currentUserId': FieldValue.delete(),
        });
      } else {
        // Add or update reaction
        await messageRef.update({'reactions.$currentUserId': reaction});
      }
    } catch (e) {
      Get.snackbar(
        'Error',
        'Failed to update reaction: ${e.toString()}',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }

  Widget _buildReactionsRow(Map<String, dynamic> reactions, bool isMe) {
    // Group reactions by type and count them
    final reactionCounts = <String, int>{};
    reactions.forEach((userId, reaction) {
      reactionCounts[reaction] = (reactionCounts[reaction] ?? 0) + 1;
    });

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 2,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Show reactions in order
          ...reactionCounts.entries.map((entry) {
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Text(
                '${entry.key}${entry.value > 1 ? entry.value : ''}',
                style: const TextStyle(fontSize: 14),
              ),
            );
          }).toList(),
        ],
      ),
    );
  }

  void _showMessageOptions(
    BuildContext context,
    String messageId,
    Map<String, dynamic> currentReactions,
    bool canDelete,
  ) {
    final currentUserId = chatController.currentUserId;
    final currentUserReaction = currentReactions[currentUserId];

    final reactions = ['❤️', '😂', '😮', '😢', '👍', '👎'];

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Reaction options
              Text(
                'React to message',
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              // Current reaction (if any)
              if (currentUserReaction != null)
                Column(
                  children: [
                    ListTile(
                      leading: Text(
                        currentUserReaction,
                        style: TextStyle(fontSize: 24),
                      ),
                      title: Text('Remove Reaction'),
                      onTap: () {
                        Navigator.pop(context);
                        chatController.removeReaction(
                          chatRoomId: widget.chatRoomId,
                          messageId: messageId,
                        );
                      },
                    ),
                    const Divider(),
                  ],
                ),
              // Reaction options grid
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 6,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                ),
                itemCount: reactions.length,
                itemBuilder: (context, index) {
                  return GestureDetector(
                    onTap: () {
                      Navigator.pop(context);
                      chatController.addReaction(
                        chatRoomId: widget.chatRoomId,
                        messageId: messageId,
                        reaction: reactions[index],
                      );
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.grey[200],
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Center(
                        child: Text(
                          reactions[index],
                          style: TextStyle(fontSize: 24),
                        ),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
              // Delete option (only for user's own messages)
              if (canDelete)
                Column(
                  children: [
                    const Divider(),
                    ListTile(
                      leading: Icon(Icons.delete, color: Colors.red),
                      title: Text(
                        'Delete Message',
                        style: TextStyle(color: Colors.red),
                      ),
                      onTap: () {
                        Navigator.pop(context);
                        _showDeleteDialog(context, messageId);
                      },
                    ),
                  ],
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSystemMessage(Map<String, dynamic> messageData) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      child: Center(
        child: Container(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.8,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.grey[200],
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 4,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Text(
            messageData["message"],
            style: GoogleFonts.poppins(
              fontSize: 13,
              color: Colors.black87,
              fontStyle: FontStyle.italic,
            ),
            textAlign: TextAlign.center,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
  }

  Widget _buildMediaWidget(
    Map<String, dynamic> messageData,
    BuildContext context,
  ) {
    final String mediaType = messageData["mediaType"];
    final String mediaUrl = messageData["mediaUrl"];
    final String? thumbnailUrl = messageData["thumbnailUrl"];
    final String fileName = messageData["fileName"] ?? mediaUrl.split('/').last;

    switch (mediaType) {
      case "image":
        return _buildImageMessage(mediaUrl, context);
      case "video":
        return _buildVideoMessage(mediaUrl, thumbnailUrl, fileName, context);
      case "file":
        return _buildFileMessage(mediaUrl, fileName);
      default:
        return const SizedBox();
    }
  }

  Widget _buildImageMessage(String imageUrl, BuildContext context) {
    return GestureDetector(
      onTap: () => Get.to(() => FullScreenImageViewer(imageUrl: imageUrl)),
      child: Container(
        margin: const EdgeInsets.only(bottom: 6),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Stack(
            children: [
              CachedNetworkImage(
                imageUrl: imageUrl,
                width: MediaQuery.of(context).size.width * 0.6,
                height: MediaQuery.of(context).size.width * 0.6,
                fit: BoxFit.cover,
                placeholder: (context, url) => Container(
                  color: Colors.grey[300],
                  child: Center(
                    child: SpinKitCircle(
                      size: 30,
                      color: AppColor.secondaryColor,
                    ),
                  ),
                ),
                errorWidget: (context, url, error) => const Icon(Icons.error),
              ),
              Positioned(
                bottom: 8,
                right: 8,
                child: _buildDownloadIcon(mediaUrl: imageUrl, type: 'image'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildVideoMessage(
    String videoUrl,
    String? thumbnailUrl,
    String fileName,
    BuildContext context,
  ) {
    return GestureDetector(
      onTap: () => Get.to(() => VideoPlayerScreen(videoUrl: videoUrl)),
      child: Container(
        margin: const EdgeInsets.only(bottom: 6),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (thumbnailUrl != null)
                CachedNetworkImage(
                  imageUrl: thumbnailUrl,
                  width: MediaQuery.of(context).size.width * 0.6,
                  height: MediaQuery.of(context).size.width * 0.6,
                  fit: BoxFit.cover,
                  placeholder: (context, url) =>
                      Container(color: Colors.grey[300]),
                  errorWidget: (context, url, error) =>
                      Container(color: Colors.black26),
                )
              else
                Container(
                  width: MediaQuery.of(context).size.width * 0.6,
                  height: MediaQuery.of(context).size.width * 0.6,
                  color: Colors.black26,
                ),
              const Icon(
                Icons.play_circle_filled,
                size: 50,
                color: Colors.white70,
              ),
              Positioned(
                bottom: 8,
                right: 8,
                child: _buildDownloadIcon(mediaUrl: videoUrl, type: 'video'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFileMessage(String fileUrl, String fileName) {
    return GestureDetector(
      onTap: () => chatController.downloadAndOpenFile(fileUrl, fileName),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.grey[300],
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.insert_drive_file, size: 30, color: Colors.blue),
            const SizedBox(width: 10),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    fileName,
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "Tap to download",
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: Colors.black54,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDownloadIcon({required String mediaUrl, required String type}) {
    return GestureDetector(
      onTap: () async {
        final fileName = mediaUrl.split('/').last;
        final success = await chatController.downloadMedia(
          mediaUrl,
          type,
          fileName,
        );
        if (success) {
          Get.snackbar(
            'Success',
            'File saved to SemaNow folder',
            snackPosition: SnackPosition.BOTTOM,
            backgroundColor: Colors.green,
            colorText: Colors.white,
          );
        }
      },
      // child: Container(
      //   padding: const EdgeInsets.all(6),
      //   decoration: BoxDecoration(
      //     color: Colors.black54,
      //     shape: BoxShape.circle,
      //   ),
      //   child: const Icon(
      //     Icons.download,
      //     size: 18,
      //     color: Colors.white,
      //   ),
      // ),
    );
  }

  Widget _buildMessageInput() {
    // For groups, check membership status first
    if (widget.isGroup && !_isMember) {
      return _buildDisabledInput('You are no longer a member of this group');
    }

    // Check if current user blocked the other user
    if (_isBlocked) {
      return _buildDisabledInput(
        'You have blocked this user. Unblock to resume messaging.',
      );
    }

    // Check if other user blocked current user
    if (_isBlockedByOther) {
      return _buildDisabledInput(
        'You have been blocked by ${widget.name}. You can\'t send messages.',
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.2),
            blurRadius: 4,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Adjusted PopupMenuButton with proper padding and constraints
          Container(
            height: 34, // Fixed height to match other elements
            child: PopupMenuButton<int>(
              padding: EdgeInsets.zero,
              offset: const Offset(0, -190), // Adjust vertical position of menu
              constraints: BoxConstraints(
                minWidth: 150, // Ensure menu has proper width
              ),
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: 1,
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.photo, color: AppColor.secondaryColor),
                    title: const Text("Photos"),
                  ),
                ),
                PopupMenuItem(
                  value: 2,
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      Icons.videocam,
                      color: AppColor.secondaryColor,
                    ),
                    title: const Text("Videos"),
                  ),
                ),
                PopupMenuItem(
                  value: 3,
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      Icons.attach_file,
                      color: AppColor.secondaryColor,
                    ),
                    title: const Text("Files"),
                  ),
                ),
              ],
              onSelected: (value) async {
                chatController.isSending.value = true;
                try {
                  if (widget.isGroup) {
                    _handleGroupMediaSelection(value);
                  } else {
                    _handleMediaSelection(value);
                  }
                } finally {
                  chatController.isSending.value = false;
                }
              },
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColor.secondaryColor,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.add, color: Colors.white, size: 20),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: chatController.messageController,
              minLines: 1,
              maxLines: 3,
              onChanged: (value) {
                // Update the send button state when text changes
                chatController.isMessageEmpty.value = value.trim().isEmpty;
              },
              decoration: InputDecoration(
                hintText: "Type a message...",
                border: InputBorder.none,
                hintStyle: GoogleFonts.poppins(
                  fontSize: 14,
                  color: Colors.black54,
                ),
              ),
            ),
          ),
          Obx(() {
            if (chatController.isSending.value) {
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColor.secondaryColor,
                  ),
                ),
              );
            } else {
              return IconButton(
                icon: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: chatController.isMessageEmpty.value
                        ? Colors
                              .grey // Disabled color
                        : AppColor.secondaryColor, // Enabled color
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.send, color: Colors.white, size: 20),
                ),
                onPressed: chatController.isMessageEmpty.value
                    ? null // Disable when empty
                    : () {
                        if (chatController.messageController.text
                            .trim()
                            .isNotEmpty) {
                          chatController.sendMessage(
                            chatRoomId: widget.chatRoomId,
                            receiverId: widget.isGroup ? null : widget.userID,
                            senderName: widget.name,
                            messageText: chatController.messageController.text
                                .trim(),
                            isGroup: widget.isGroup,
                          );
                        }
                      },
              );
            }
          }),
        ],
      ),
    );
  }

  Widget _buildDisabledInput(String message) {
    return Container(
      padding: const EdgeInsets.all(16),
      color: Colors.grey[100],
      child: Center(
        child: Text(
          message,
          style: GoogleFonts.poppins(color: Colors.grey[600], fontSize: 14),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }

  void _handleMediaSelection(int value) {
    switch (value) {
      case 1:
        chatController.pickImage(widget.chatRoomId, widget.userID, widget.name);
        break;
      case 2:
        chatController.pickVideo(widget.chatRoomId, widget.userID, widget.name);
        break;
      case 3:
        chatController.pickFile(widget.chatRoomId, widget.userID, widget.name);
        break;
    }
  }

  void _handleGroupMediaSelection(int value) {
    switch (value) {
      case 1:
        chatController.pickImage(
          widget.chatRoomId,
          null,
          widget.name,
          isGroup: true,
        );
        break;
      case 2:
        chatController.pickVideo(
          widget.chatRoomId,
          null,
          widget.name,
          isGroup: true,
        );
        break;
      case 3:
        chatController.pickFile(
          widget.chatRoomId,
          null,
          widget.name,
          isGroup: true,
        );
        break;
    }
  }

  void _showDeleteDialog(BuildContext context, String messageId) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: Colors.white,
          title: Text("Delete Message"),
          content: Text("Are you sure you want to delete this message?"),
          actions: [
            TextButton(
              child: Text("Cancel"),
              onPressed: () => Navigator.of(context).pop(),
            ),
            TextButton(
              child: Text("Delete", style: TextStyle(color: Colors.red)),
              onPressed: () {
                Navigator.of(context).pop();
                _deleteMessage(messageId);
              },
            ),
          ],
        );
      },
    );
  }

  Future<void> _deleteMessage(String messageId) async {
    try {
      await chatController.deleteMessage(
        chatRoomId: widget.chatRoomId,
        messageId: messageId,
        isGroup: widget.isGroup,
      );
      Get.showSnackbar(
        GetSnackBar(
          message: 'Message deleted',
          duration: Duration(seconds: 2),
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: AppColor.secondaryColor,
          borderRadius: 8.0,
          margin: EdgeInsets.all(10),
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          animationDuration: Duration(milliseconds: 300),
          forwardAnimationCurve: Curves.easeOutQuart,
          reverseAnimationCurve: Curves.easeInQuart,
          icon: Icon(Icons.check_circle, color: Colors.white),
          shouldIconPulse: false,
          boxShadows: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 8,
              spreadRadius: 2,
              offset: Offset(0, 2),
            ),
          ],
        ),
      );
    } catch (e) {
      Get.showSnackbar(
        GetSnackBar(
          message: 'Failed to delete: ${e.toString()}',
          duration: Duration(seconds: 2),
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red,
          borderRadius: 8.0,
          margin: EdgeInsets.all(10),
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          animationDuration: Duration(milliseconds: 300),
          forwardAnimationCurve: Curves.easeOutQuart,
          reverseAnimationCurve: Curves.easeInQuart,
          icon: Icon(Icons.error_outline, color: Colors.white),
          shouldIconPulse: false,
          boxShadows: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 8,
              spreadRadius: 2,
              offset: Offset(0, 2),
            ),
          ],
        ),
      );
    }
  }
}
