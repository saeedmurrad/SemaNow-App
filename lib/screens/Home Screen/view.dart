import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../Messages Screen/view.dart';
import '../New Chat Screen/view.dart';
import '../Settings Screen/view.dart';
import '../Update Profile Screen/view.dart';
import '../../controllers/User Profile Controller/controller.dart';
import '../../utilis/colors.dart';

class ChatScreen extends StatefulWidget {
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final String currentUserId = FirebaseAuth.instance.currentUser!.uid;
  final ProfileController profileController = Get.put(ProfileController());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'SemaNow',
          style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
        ),
        backgroundColor: AppColor.secondaryColor,
        actions: [
          FutureBuilder(
            future: profileController.getUserInfo(),
            builder: (context, AsyncSnapshot snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return Padding(
                  padding: EdgeInsets.only(right: 16),
                  child: CircleAvatar(
                    backgroundColor: Colors.grey[300],
                    child: Icon(Icons.person, color: Colors.white),
                  ),
                );
              }

              if (snapshot.hasError || !snapshot.hasData) {
                return Padding(
                  padding: EdgeInsets.only(right: 16),
                  child: CircleAvatar(
                    backgroundColor: Colors.grey[300],
                    child: Icon(Icons.person, color: Colors.white),
                  ),
                );
              }

              String profileImage = snapshot.data.profileImage;

              return GestureDetector(
                onTap: () {
                  Navigator.push(context, MaterialPageRoute(builder: (context) => UpdateProfileScreen())).then((_) {
                    setState(() {});
                  });
                },
                child: Padding(
                  padding: EdgeInsets.only(right: 16),
                  child: CircleAvatar(
                    backgroundImage: profileImage.isNotEmpty
                        ? NetworkImage(profileImage)
                        : AssetImage("assets/default_avatar.png") as ImageProvider,
                  ),
                ),
              );
            },
          ),
          PopupMenuButton<String>(
            color: Colors.white,
            onSelected: (value) {
              if (value == 'Settings') {
                Navigator.push(context, MaterialPageRoute(builder: (context) => SettingsScreen()));
              }
            },
            itemBuilder: (BuildContext context) {
              return [
                const PopupMenuItem(value: 'Settings', child: Text('Settings')),
              ];
            },
            icon: const Icon(Icons.more_vert, color: Colors.white),
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('chats')
            .where(Filter.or(
          Filter('users', arrayContains: currentUserId),
          Filter('members', arrayContains: currentUserId),
        ))
            .orderBy("lastMessageTime", descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            print('Error: ${snapshot.error}');
            return Center(child: Text('Error loading chats'));
          }
          if (snapshot.hasData) {
            print('Found ${snapshot.data!.docs.length} chats');
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator(
              color: AppColor.secondaryColor,
            ));
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return Center(
              child: Text(
                "No recent chats",
                style: GoogleFonts.poppins(
                  color: Colors.black,
                  fontSize: 18,
                  fontWeight: FontWeight.w500,
                ),
              ),
            );
          }

          var chatRooms = snapshot.data!.docs;

          return ListView.builder(
            itemCount: chatRooms.length,
            itemBuilder: (context, index) {
              var chatData = chatRooms[index].data() as Map<String, dynamic>;
              String chatRoomId = chatRooms[index].id;
              bool isGroup = chatData["isGroup"] ?? false;

              if (isGroup) {
                return _buildGroupChatTile(chatData, chatRoomId);
              } else {
                return _buildIndividualChatTile(chatData, chatRoomId);
              }
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(context, MaterialPageRoute(builder: (context) => NewChatScreen()));
        },
        backgroundColor: AppColor.secondaryColor,
        child: const Icon(Icons.chat, color: Colors.white),
      ),
    );
  }

  Widget _buildGroupChatTile(Map<String, dynamic> chatData, String chatRoomId) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _getGroupDetails(chatData),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return ListTile(
            leading: CircleAvatar(
              radius: 25,
              backgroundColor: Colors.grey[300],
              child: Icon(Icons.group, color: Colors.white),
            ),
            title: Text("Loading..."),
          );
        }

        final groupDetails = snapshot.data!;
        final lastSenderName = groupDetails[0]['name'];
        final memberCount = groupDetails[1]['memberCount'];
        final isCurrentUserAdmin = groupDetails[1]['isAdmin'];
        final int unreadCount = chatData['unreadCounts']?[currentUserId] ?? 0;

        return ListTile(
          leading: CircleAvatar(
            radius: 25,
            backgroundColor: Colors.grey[300],
            backgroundImage: chatData["groupAvatar"] != null && chatData["groupAvatar"].isNotEmpty
                ? NetworkImage(chatData["groupAvatar"])
                : null,
            child: chatData["groupAvatar"] == null || chatData["groupAvatar"].isEmpty
                ? Icon(Icons.group, color: Colors.white)
                : null,
          ),
          title: Row(
            children: [
              Expanded(
                child: Text(
                  chatData["groupName"] ?? "Group Chat",
                  style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 16),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              SizedBox(width: 6),
              Icon(Icons.group, size: 16, color: Colors.grey),
              if (isCurrentUserAdmin)
                Padding(
                  padding: EdgeInsets.only(left: 4),
                  child: Icon(Icons.star, size: 16, color: Colors.amber),
                ),
            ],
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (lastSenderName.isNotEmpty && chatData["lastMessage"] != null)
                Text(
                  "$lastSenderName: ${chatData["lastMessage"]}",
                  style: GoogleFonts.poppins(fontSize: 14),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              Text(
                "$memberCount members",
                style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
          trailing: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                chatData["lastMessageTime"] != null
                    ? _formatTimestamp(chatData["lastMessageTime"])
                    : "",
                style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey),
              ),
              if (unreadCount > 0)
                Container(
                  margin: const EdgeInsets.only(top: 4),
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColor.secondaryColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    unreadCount.toString(),
                    style: const TextStyle(color: Colors.white, fontSize: 12),
                  ),
                ),
            ],
          ),
          onTap: () async {
            await FirebaseFirestore.instance.collection('chats').doc(chatRoomId).update({
              'unreadCounts.$currentUserId': 0,
            });
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => MessageScreen(
                  chatRoomId: chatRoomId,
                  name: chatData["groupName"] ?? "Group Chat",
                  avatar: chatData["groupAvatar"] ?? "",
                  userID: "",
                  isGroup: true,
                  adminId: chatData["admin"],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildIndividualChatTile(Map<String, dynamic> chatData, String chatRoomId) {
    List<dynamic> participants = chatData["participants"] ?? chatData["users"] ?? [];
    final int unreadCount = chatData['unreadCounts']?[currentUserId] ?? 0;
    String? otherUserId = participants.firstWhere(
          (id) => id != currentUserId,
      orElse: () => null,
    );

    if (otherUserId == null) {
      return const SizedBox.shrink();
    }

    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance.collection("users").doc(otherUserId).get(),
      builder: (context, userSnapshot) {
        if (!userSnapshot.hasData || !userSnapshot.data!.exists) {
          return const SizedBox.shrink();
        }
        var userData = userSnapshot.data!.data() as Map<String, dynamic>;

        return ListTile(
          leading: CircleAvatar(
            radius: 25,
            backgroundImage: userData["profileImage"] != null && userData["profileImage"].isNotEmpty
                ? NetworkImage(userData["profileImage"])
                : const AssetImage("assets/default_avatar.png") as ImageProvider,
          ),
          title: Text(
            userData["name"] ?? "Unknown",
            style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 16),
            overflow: TextOverflow.ellipsis,
            maxLines: 1,
          ),
          subtitle: Text(
            chatData["lastMessage"] ?? "No messages yet",
            style: GoogleFonts.poppins(fontSize: 14),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                chatData["lastMessageTime"] != null
                    ? _formatTimestamp(chatData["lastMessageTime"])
                    : "",
                style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey),
              ),
              if (unreadCount > 0)
                Container(
                  margin: const EdgeInsets.only(top: 4),
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColor.secondaryColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    unreadCount.toString(),
                    style: const TextStyle(color: Colors.white, fontSize: 12),
                  ),
                ),
            ],
          ),
          onTap: () async{
            await FirebaseFirestore.instance.collection('chats').doc(chatRoomId).update({
              'unreadCounts.$currentUserId': 0,
            });
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => MessageScreen(
                  chatRoomId: chatRoomId,
                  name: userData["name"],
                  avatar: userData["profileImage"] ?? "",
                  userID: otherUserId,
                  isGroup: false,
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<List<Map<String, dynamic>>> _getGroupDetails(Map<String, dynamic> chatData) async {
    String lastSenderName = "";
    if (chatData["lastSenderId"] != null) {
      final senderDoc = await FirebaseFirestore.instance
          .collection("users")
          .doc(chatData["lastSenderId"])
          .get();
      if (senderDoc.exists) {
        lastSenderName = senderDoc["name"] ?? "";
      }
    }

    final members = List<String>.from(chatData["participants"] ?? chatData["members"] ?? []);
    final isCurrentUserAdmin = chatData["admin"] == currentUserId;

    return [
      {"name": lastSenderName},
      {
        "memberCount": members.length,
        "isAdmin": isCurrentUserAdmin,
      }
    ];
  }

  String _formatTimestamp(Timestamp? timestamp) {
    if (timestamp == null) return "No messages";
    DateTime dateTime = timestamp.toDate();
    return DateFormat('hh:mm a').format(dateTime);
  }
}