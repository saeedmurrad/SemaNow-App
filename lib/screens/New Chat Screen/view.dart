import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../controllers/Group Controller/group_binding.dart';
import '../Messages Screen/Create Group Screen/view.dart';
import '../Messages Screen/view.dart';
import '../../utilis/colors.dart';

class NewChatScreen extends StatefulWidget {
  @override
  _NewChatScreenState createState() => _NewChatScreenState();
}

class _NewChatScreenState extends State<NewChatScreen> {
  String searchQuery = "";
  final String currentUserID = FirebaseAuth.instance.currentUser?.uid ?? "";
  List<String> selectedUsers = []; // For group creation
  TextEditingController groupNameController = TextEditingController();
  bool isCreatingGroup = false;

  String formatTimestamp(Timestamp? timestamp) {
    if (timestamp == null) return "";
    return DateFormat('hh:mm a').format(timestamp.toDate());
  }

  // Create a new group chat
  Future<void> createGroupChat() async {
    if (selectedUsers.isEmpty || groupNameController.text.trim().isEmpty) return;

    final chatRoomId = FirebaseFirestore.instance.collection('chats').doc().id;
    final members = [...selectedUsers, currentUserID]; // Include current user

    try {
      await FirebaseFirestore.instance.collection('chats').doc(chatRoomId).set({
        'isGroup': true,
        'groupName': groupNameController.text.trim(),
        'members': members,
        'admin': currentUserID,
        'createdAt': FieldValue.serverTimestamp(),
        'lastMessage': "Group created",
        'lastMessageTime': FieldValue.serverTimestamp(),
      });

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => MessageScreen(
            chatRoomId: chatRoomId,
            name: groupNameController.text.trim(),
            avatar: "", // You can add group avatar later
            userID: "", // Not needed for groups
            isGroup: true,
          ),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to create group: $e')),
      );
    }
  }

  // Toggle user selection for group
  void toggleUserSelection(String userId) {
    setState(() {
      if (selectedUsers.contains(userId)) {
        selectedUsers.remove(userId);
      } else {
        selectedUsers.add(userId);
      }
    });
  }

  // Show group creation dialog
  void showGroupCreationDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text("Create Group"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: groupNameController,
              decoration: InputDecoration(
                labelText: "Group Name",
                border: OutlineInputBorder(),
              ),
            ),
            SizedBox(height: 16),
            Text(
              "Selected Members: ${selectedUsers.length}",
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              createGroupChat();
            },
            child: Text("Create"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: Icon(Icons.arrow_back, color: Colors.white),
        ),
        title: Text(
          isCreatingGroup ? "Select Members" : "New Chat",
          style: GoogleFonts.poppins(
              color: Colors.white, fontWeight: FontWeight.w500),
        ),
        backgroundColor: AppColor.secondaryColor,
        actions: [
          if (isCreatingGroup)
            IconButton(
              icon: Icon(Icons.check, color: Colors.white),
              onPressed: selectedUsers.isNotEmpty
                  ? showGroupCreationDialog
                  : null,
            ),
          if (!isCreatingGroup)
            IconButton(
              icon: Icon(Icons.group_add, color: Colors.white),
              onPressed: () => Get.to(
                    () => CreateGroupScreen(),
                binding: GroupBinding(),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.all(8.0),
            child: SizedBox(
              height: 50,
              child: TextField(
                onChanged: (value) {
                  setState(() {
                    searchQuery = value.toLowerCase();
                  });
                },
                decoration: InputDecoration(
                  hintText: "Search",
                  prefixIcon: Icon(Icons.search),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
          ),
          if (isCreatingGroup && selectedUsers.isNotEmpty)
            Container(
              height: 80,
              padding: EdgeInsets.symmetric(horizontal: 8),
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: selectedUsers.length,
                itemBuilder: (context, index) {
                  return FutureBuilder<DocumentSnapshot>(
                    future: FirebaseFirestore.instance
                        .collection('users')
                        .doc(selectedUsers[index])
                        .get(),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) return SizedBox();
                      final user = snapshot.data!.data() as Map<String, dynamic>? ?? {};
                      return Padding(
                        padding: EdgeInsets.all(4),
                        child: Column(
                          children: [
                            Stack(
                              children: [
                                CircleAvatar(
                                  radius: 25,
                                  backgroundImage: user["profileImage"] != null && user["profileImage"].isNotEmpty
                                      ? NetworkImage(user["profileImage"])
                                      : null,
                                  child: user["profileImage"] == null || user["profileImage"].isEmpty
                                      ? Icon(Icons.person)
                                      : null,
                                ),
                                Positioned(
                                  right: 0,
                                  top: 0,
                                  child: GestureDetector(
                                    onTap: () =>
                                        toggleUserSelection(selectedUsers[index]),
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: Colors.red,
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(
                                        Icons.close,
                                        size: 16,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 4),
                            Text(
                              user["name"] ?? "Unknown",
                              style: TextStyle(fontSize: 12),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('users').snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return Center(child: CircularProgressIndicator(
                    color: AppColor.secondaryColor,
                  ));
                }
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return Center(child: Text("No users found"));
                }

                var users = snapshot.data!.docs.map((doc) {
                  final data = doc.data() as Map<String, dynamic>? ?? {};
                  return {
                    "name": data["name"] ?? "Unknown",
                    "avatar": data["profileImage"] ?? "", // Default to empty string if field doesn't exist
                    "id": doc.id,
                  };
                }).toList();

                var filteredUsers = users.where((user) {
                  return user["id"] != currentUserID &&
                      user["name"]!.toLowerCase().contains(searchQuery);
                }).toList();

                return ListView.builder(
                  itemCount: filteredUsers.length,
                  itemBuilder: (context, index) {
                    final user = filteredUsers[index];
                    final isSelected = selectedUsers.contains(user["id"]);

                    if (isCreatingGroup) {
                      return _buildSelectableUserItem(user, isSelected);
                    } else {
                      return _buildUserChatItem(user);
                    }
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSelectableUserItem(Map<String, dynamic> user, bool isSelected) {
    return ListTile(
      leading: Stack(
        children: [
          CircleAvatar(
            radius: 25,
            backgroundColor: Colors.grey[300],
            backgroundImage: (user["avatar"] != null && user["avatar"].isNotEmpty)
                ? NetworkImage(user["avatar"]!)
                : null,
            child: (user["avatar"] == null || user["avatar"].isEmpty) ? Icon(Icons.person) : null,
          ),
          if (isSelected)
            Positioned(
              bottom: 0,
              right: 0,
              child: Container(
                padding: EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppColor.secondaryColor,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.check,
                  size: 16,
                  color: Colors.white,
                ),
              ),
            ),
        ],
      ),
      title: Text(
        user["name"]!,
        style: GoogleFonts.poppins(
            fontSize: 16, fontWeight: FontWeight.bold),
      ),
      onTap: () => toggleUserSelection(user["id"]!),
    );
  }

  Widget _buildUserChatItem(Map<String, dynamic> user) {
    String selectedUserId = user["id"]!;
    List<String> ids = [currentUserID, selectedUserId];
    ids.sort();
    String chatRoomId = ids.join("_");

    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance.collection("chats").doc(chatRoomId).get(),
      builder: (context, chatSnapshot) {
        String lastMessage = "";
        String lastMessageTime = "No messages";

        if (chatSnapshot.hasData && chatSnapshot.data!.exists) {
          var chatData = chatSnapshot.data!.data() as Map<String, dynamic>? ?? {};
          lastMessage = chatData["lastMessage"] ?? "";
          lastMessageTime = formatTimestamp(chatData["lastMessageTime"]);
        }

        return ListTile(
          leading: CircleAvatar(
            radius: 25,
            backgroundColor: Colors.grey[300],
            backgroundImage: user["avatar"]!.isNotEmpty
                ? NetworkImage(user["avatar"]!)
                : null,
            child: user["avatar"]!.isEmpty ? Icon(Icons.person) : null,
          ),
          title: Text(
            user["name"]!,
            style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          subtitle: Text(
            lastMessage.isNotEmpty ? lastMessage : "No messages",
            style: GoogleFonts.poppins(fontSize: 14, color: Colors.grey[700]),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: Text(
            lastMessageTime,
            style: GoogleFonts.poppins(fontSize: 12, color: Colors.black54),
          ),
          onTap: () async {
            DocumentReference chatRef = FirebaseFirestore.instance.collection("chats").doc(chatRoomId);
            DocumentSnapshot chatDoc = await chatRef.get();

            if (!chatDoc.exists) {
              await chatRef.set({
                "users": ids,
                "lastMessage": "",
                "lastMessageTime": FieldValue.serverTimestamp(),
              });
            }

            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => MessageScreen(
                  chatRoomId: chatRoomId,
                  name: user["name"]!,
                  avatar: user["avatar"]!,
                  userID: selectedUserId,
                  isGroup: false,
                ),
              ),
            );
          },
        );
      },
    );
  }
}