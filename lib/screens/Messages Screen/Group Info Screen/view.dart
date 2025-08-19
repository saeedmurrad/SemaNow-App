import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:logger/logger.dart';
import '../../../controllers/Chat Conroller/controller.dart';
import '../../../utilis/colors.dart';

class GroupInfoScreen extends StatelessWidget {
  final String chatRoomId;
  final bool isAdmin;
  final ChatController chatController = Get.find();
  final Logger _logger = Logger();

  GroupInfoScreen({required this.chatRoomId, required this.isAdmin});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Group Info", style: GoogleFonts.poppins()),
        backgroundColor: AppColor.secondaryColor,
        elevation: 0,
      ),
      body: FutureBuilder<List<dynamic>>(
        future: _loadGroupData(),
        builder: (context, AsyncSnapshot<List<dynamic>> snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return _buildLoadingIndicator();
          }

          if (snapshot.hasError) {
            return _buildErrorWidget(snapshot.error);
          }

          if (!snapshot.hasData || snapshot.data == null) {
            return _buildNoDataWidget();
          }

          try {
            final members = snapshot.data![0] as List<Map<String, dynamic>>;
            final groupData = snapshot.data![1] as DocumentSnapshot;

            if (!groupData.exists) {
              return _buildErrorWidget('This group no longer exists');
            }

            return _buildContent(members, groupData.data() as Map<String, dynamic>);
          } catch (e) {
            _logger.e('UI rendering error', error: e, stackTrace: StackTrace.current);
            return _buildErrorWidget('Error displaying group information');
          }
        },
      ),
    );
  }

  Future<List<dynamic>> _loadGroupData() async {
    try {
      return await Future.wait([
        _getGroupMembersWithFallback(),
        _getGroupDocument(),
      ]);
    } catch (e) {
      _logger.e('Data loading error', error: e, stackTrace: StackTrace.current);
      rethrow;
    }
  }

  Future<List<Map<String, dynamic>>> _getGroupMembersWithFallback() async {
    try {
      return await chatController.getGroupMembers(chatRoomId);
    } catch (e) {
      _logger.w('Using fallback for group members', error: e);
      final groupDoc = await FirebaseFirestore.instance
          .collection("chats")
          .doc(chatRoomId)
          .get();

      if (!groupDoc.exists) throw Exception('Group not found');

      final memberIds = List<String>.from(groupDoc['members'] ?? []);
      return memberIds.map((id) => {'id': id, 'name': 'Member', 'avatar': ''}).toList();
    }
  }

  Future<DocumentSnapshot> _getGroupDocument() async {
    final doc = await FirebaseFirestore.instance
        .collection("chats")
        .doc(chatRoomId)
        .get();

    if (!doc.exists) {
      throw Exception('Group not found');
    }
    return doc;
  }

  Widget _buildLoadingIndicator() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(color: AppColor.secondaryColor),
          SizedBox(height: 16),
          Text(
            "Loading group information...",
            style: GoogleFonts.poppins(color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorWidget(dynamic error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 48, color: Colors.redAccent),
            SizedBox(height: 16),
            Text(
              "Couldn't load group info",
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            SizedBox(height: 8),
            Text(
              error.toString(),
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(color: Colors.grey),
            ),
            SizedBox(height: 20),
            ElevatedButton(
              onPressed: () => Get.forceAppUpdate(),
              child: Text("Try Again", style: GoogleFonts.poppins()),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColor.secondaryColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNoDataWidget() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.group_off, size: 48, color: Colors.grey),
          SizedBox(height: 16),
          Text(
            "No group information available",
            style: GoogleFonts.poppins(fontSize: 16, color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(List<Map<String, dynamic>> members, Map<String, dynamic> groupData) {
    return Column(
      children: [
        _buildGroupHeader(groupData, members),
        _buildActionButtons(groupData),
        _buildMembersSection(members, groupData),
      ],
    );
  }

  Widget _buildGroupHeader(Map<String, dynamic> groupData, List<Map<String, dynamic>> members) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: AppColor.secondaryColor, width: 2),
            ),
            child: CircleAvatar(
              radius: 48,
              backgroundImage: groupData['groupAvatar'] != null
                  ? NetworkImage(groupData['groupAvatar'])
                  : null,
              child: groupData['groupAvatar'] == null
                  ? Icon(Icons.group, size: 40, color: Colors.white)
                  : null,
              backgroundColor: Colors.grey[300],
            ),
          ),
          SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Text(
              groupData['groupName'] ?? 'Unnamed Group',
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.poppins(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          SizedBox(height: 4),
          Text(
            "${members.length} ${members.length == 1 ? 'member' : 'members'}",
            style: GoogleFonts.poppins(
              color: Colors.grey,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }


  Widget _buildActionButtons(Map<String, dynamic> groupData) {
    return Column(
      children: [
        if (isAdmin) _buildActionTile(
          icon: Icons.edit,
          title: "Edit group info",
          color: AppColor.secondaryColor,
          onTap: () => _showEditDialog(groupData),
        ),
        if (isAdmin) _buildActionTile(
          icon: Icons.camera_alt,
          title: "Change group photo",
          color: AppColor.secondaryColor,
          onTap: () => _changeGroupPhoto(),
        ),
        // if (isAdmin) _buildActionTile(
        //   icon: Icons.person_add,
        //   title: "Add members",
        //   color: AppColor.secondaryColor,
        //   onTap: _showAddMembersDialog,
        // ),
        _buildActionTile(
          icon: Icons.exit_to_app,
          title: "Exit group",
          color: Colors.red,
          onTap: _confirmExitGroup,
        ),
      ],
    );
  }

  Future<void> _changeGroupPhoto() async {
    try {
      final pickedFile = await ImagePicker().pickImage(source: ImageSource.gallery);
      if (pickedFile == null) return;

      Get.dialog(
        Center(child: CircularProgressIndicator(
          color: AppColor.secondaryColor,
        )),
        barrierDismissible: false,
      );

      final File imageFile = File(pickedFile.path);
      final downloadUrl = await chatController.uploadGroupAvatar(chatRoomId, imageFile);
      await chatController.updateGroupInfo(chatRoomId, newAvatarUrl: downloadUrl);

      Get.back(); // Close loading dialog
      Get.forceAppUpdate(); // Refresh the screen
    } catch (e) {
      Get.back(); // Close loading dialog if still open
      Get.snackbar(
        "Error",
        "Failed to change group photo: ${e.toString()}",
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  Widget _buildActionTile({
    required IconData icon,
    required String title,
    required Color color,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: color),
      title: Text(title, style: GoogleFonts.poppins()),
      onTap: onTap,
      contentPadding: EdgeInsets.symmetric(horizontal: 24),
    );
  }

  Widget _buildMembersSection(List<Map<String, dynamic>> members, Map<String, dynamic> groupData) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
            child: Text(
              "Members",
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.w600,
                fontSize: 16,
              ),
            ),
          ),
          Expanded(
            child: _buildMembersList(members, groupData['admin']),
          ),
        ],
      ),
    );
  }

  Widget _buildMembersList(List<Map<String, dynamic>> members, String adminId) {
    return ListView.builder(
      itemCount: members.length,
      itemBuilder: (context, index) {
        final member = members[index];
        return _buildMemberTile(member, adminId);
      },
    );
  }

  Widget _buildMemberTile(Map<String, dynamic> member, String adminId) {
    final isAdmin = member['id'] == adminId;
    final isCurrentUser = member['id'] == chatController.currentUserId;

    return ListTile(
      leading: CircleAvatar(
        radius: 22,
        backgroundImage: member['avatar'] != null && member['avatar'].isNotEmpty
            ? NetworkImage(member['avatar'])
            : null,
        child: member['avatar'] == null || member['avatar'].isEmpty
            ? Icon(Icons.person, size: 22)
            : null,
      ),
      title: Text(
        member['name'] ?? 'Unknown',
        style: GoogleFonts.poppins(),
      ),
      subtitle: isAdmin
          ? Text("Admin", style: GoogleFonts.poppins(color: AppColor.secondaryColor))
          : isCurrentUser
          ? Text("You", style: GoogleFonts.poppins(color: Colors.grey))
          : null,
      trailing: this.isAdmin && !isAdmin && !isCurrentUser
          ? IconButton(
        icon: Icon(Icons.remove_circle, color: Colors.red),
        onPressed: () => _confirmRemoveMember(member),
      )
          : null,
      contentPadding: EdgeInsets.symmetric(horizontal: 24),
    );
  }

  void _showEditDialog(Map<String, dynamic> groupData) {
    final nameController = TextEditingController(text: groupData['groupName']);

    Get.defaultDialog(
      title: "Edit Group",
      content: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: InputDecoration(
                labelText: "Group Name",
                border: OutlineInputBorder(),

              ),
              maxLength: 30,
            ),
            SizedBox(height: 16),
            Obx(() => chatController.isSending.value
                ? CircularProgressIndicator(
              color: AppColor.secondaryColor,
            )
                : ElevatedButton(
              onPressed: () async {
                if (nameController.text.trim().isEmpty) {
                  Get.snackbar("Error", "Group name cannot be empty");
                  return;
                }

                try {
                  await chatController.updateGroupInfo(
                    chatRoomId,
                    newName: nameController.text.trim(),
                  );
                  Get.back();
                  Get.forceAppUpdate(); // Force UI refresh
                } catch (e) {
                  _logger.e("Error updating group", error: e);
                  Get.snackbar("Error", "Failed to update group");
                }
              },
              child: Text("Save Changes"),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColor.secondaryColor,
              ),
            )),
          ],
        ),
      ),
    );
  }

  void _showAddMembersDialog() async {
    try {
      // Get current group members to exclude them from selection
      final currentMembers = await chatController.getGroupMembers(chatRoomId);
      final currentMemberIds = currentMembers.map((m) => m['id'] as String).toList();

      // Get all users (you'll need to implement this in your ChatController)
      final allUsers = await chatController.getAllUsers();

      // Filter out current members and blocked users
      final availableUsers = allUsers.where((user) {
        return !currentMemberIds.contains(user['id']) &&
            !(user['isBlocked'] ?? false) &&
            user['id'] != chatController.currentUserId;
      }).toList();

      if (availableUsers.isEmpty) {
        Get.snackbar("Info", "No users available to add");
        return;
      }

      final selectedUsers = <String>[];

      await Get.dialog(
        AlertDialog(
          title: Text("Add Members", style: GoogleFonts.poppins()),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: availableUsers.length,
              itemBuilder: (context, index) {
                final user = availableUsers[index];
                return CheckboxListTile(
                  title: Text(user['name'] ?? 'Unknown'),
                  value: selectedUsers.contains(user['id']),
                  onChanged: (bool? value) {
                    if (value == true) {
                      selectedUsers.add(user['id']);
                    } else {
                      selectedUsers.remove(user['id']);
                    }
                  },
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Get.back(),
              child: Text("Cancel"),
            ),
            TextButton(
              onPressed: () async {
                if (selectedUsers.isEmpty) {
                  Get.snackbar("Error", "Please select at least one member");
                  return;
                }

                Get.back();
                Get.dialog(
                  Center(child: CircularProgressIndicator()),
                  barrierDismissible: false,
                );

                try {
                  await chatController.addMembersToGroup(chatRoomId, selectedUsers);
                  Get.back(); // Close loading
                  Get.forceAppUpdate(); // Refresh UI
                } catch (e) {
                  Get.back(); // Close loading
                  Get.snackbar(
                    "Error",
                    "Failed to add members: ${e.toString()}",
                    snackPosition: SnackPosition.BOTTOM,
                  );
                }
              },
              child: Text("Add"),
            ),
          ],
        ),
      );
    } catch (e) {
      Get.snackbar(
        "Error",
        "Failed to load users: ${e.toString()}",
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  void _confirmExitGroup() {
    Get.defaultDialog(
      title: "Exit Group?",
      content: Column(
        children: [
          Text("Are you sure you want to leave this group?"),
          SizedBox(height: 10),
          Obx(() => chatController.isSending.value
              ? CircularProgressIndicator()
              : SizedBox()),
        ],
      ),
      actions: [
        TextButton(
          onPressed: chatController.isSending.value ? null : () => Get.back(),
          child: Text("Cancel"),
        ),
        TextButton(
          onPressed: chatController.isSending.value
              ? null
              : () async {
            try {
              await chatController.leaveGroup(chatRoomId);

              // Success - navigate away
              Get.until((route) => route.isFirst);
              Get.back(); // Close the dialog

              // Show success message
              Get.snackbar(
                "Success",
                "You have left the group",
                snackPosition: SnackPosition.BOTTOM,
                duration: Duration(seconds: 2),
              );
            } catch (e) {
              Get.back(); // Close the dialog
              // Get.snackbar(
              //   "Error",
              //   "Could not leave group. Please try again.",
              //   snackPosition: SnackPosition.BOTTOM,
              //   duration: Duration(seconds: 3),
              // );
            }
          },
          child: Text(
            "Exit",
            style: TextStyle(color: Colors.red),
          ),
        ),
      ],
    );
  }

  void _confirmRemoveMember(Map<String, dynamic> member) {
    Get.defaultDialog(
      title: "Remove Member?",
      titleStyle: GoogleFonts.poppins(fontWeight: FontWeight.bold),
      content: Text(
        "Remove ${member['name']} from the group?",
        style: GoogleFonts.poppins(),
      ),
      actions: [
        TextButton(
          onPressed: () => Get.back(),
          child: Text("Cancel", style: GoogleFonts.poppins()),
        ),
        TextButton(
          onPressed: () async {
            Get.back(); // Close the dialog first

            // Show loading indicator
            Get.dialog(
              Center(child: CircularProgressIndicator(
                color: AppColor.secondaryColor,
              )),
              barrierDismissible: false,
            );

            try {
              await chatController.removeMemberFromGroup(chatRoomId, member['id']);
              Get.back(); // Close loading

              // Refresh the screen
              Get.forceAppUpdate();

              // Show success message
              Get.snackbar(
                "Success",
                "${member['name']} has been removed",
                snackPosition: SnackPosition.BOTTOM,
                duration: Duration(seconds: 2),
                backgroundColor: Colors.green,
                colorText: Colors.white,
              );
            } catch (e) {
              _logger.e("Error removing member", error: e);
              Get.back(); // Close loading if still open
              // Get.snackbar(
              //   "Error",
              //   "Failed to remove member: ${e.toString()}",
              //   snackPosition: SnackPosition.BOTTOM,
              //   duration: Duration(seconds: 3),
              // );
            }
          },
          child: Text(
            "Remove",
            style: GoogleFonts.poppins(color: Colors.red),
          ),
        ),
      ],
    );
  }
}