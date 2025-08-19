import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:chatapp/utilis/colors.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../controllers/Chat Conroller/controller.dart';
import '../../../controllers/Group Controller/controller.dart';
import '../view.dart';

class CreateGroupScreen extends StatelessWidget {
  final GroupController controller = Get.put(GroupController());
  final ChatController chatController = Get.find<ChatController>();
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColor.secondaryColor,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: Icon(Icons.arrow_back, color: Colors.white),
        ),
        title: Text(
          "New Group",
          style: GoogleFonts.poppins(
            color: Colors.white,
            fontWeight: FontWeight.w500,
          ),
        ),
        actions: [
          Obx(() => controller.isLoading.value
              ? Padding(
            padding: EdgeInsets.all(12),
            child: CircularProgressIndicator(
              color: Colors.white,
              strokeWidth: 2,
            ),
          )
              : IconButton(
            icon: Icon(
              Icons.check,
              color: controller.selectedUsers.isNotEmpty &&
                  controller.groupNameController.text.isNotEmpty
                  ? Colors.white
                  : Colors.white.withOpacity(0.5),
            ),
            onPressed: controller.selectedUsers.isNotEmpty &&
                controller.groupNameController.text.isNotEmpty
                ? controller.createGroup
                : null,
          )),
        ],
      ),
      body: Column(
        children: [
          _buildGroupHeader(),
          _buildSelectedUsers(),
          _buildSearchBar(),
          _buildUserList(),
        ],
      ),
    );
  }

  Widget _buildGroupHeader() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        children: [
          GestureDetector(
            onTap: controller.pickGroupImage,
            child: Obx(() => AnimatedSwitcher(
              duration: Duration(milliseconds: 300),
              child: CircleAvatar(
                key: ValueKey(controller.groupImage.value),
                backgroundColor: AppColor.secondaryColor,
                radius: 50,
                backgroundImage: controller.groupImage.value != null
                    ? FileImage(controller.groupImage.value!)
                    : null,
                child: controller.groupImage.value == null
                    ? Icon(
                  Icons.camera_alt,
                  size: 40,
                  color: Colors.white,
                )
                    : null,
              ),
            )),
          ),
          SizedBox(height: 16),
          TextField(
            controller: controller.groupNameController,
            decoration: InputDecoration(
              enabledBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: Colors.grey),
              ),
              focusedBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: AppColor.secondaryColor),
              ),
              hintStyle: TextStyle(color: Colors.grey),
              hintText: "Enter Group name",
              contentPadding: EdgeInsets.symmetric(horizontal: 16),
            ),
            onChanged: (_) => controller.update(), // Fixed this line
            maxLength: 30,
          ),
        ],
      ),
    );
  }

  Widget _buildSelectedUsers() {
    return Obx(() {
      if (controller.selectedUsers.isEmpty) return SizedBox(height: 0);

      return AnimatedContainer(
        duration: Duration(milliseconds: 300),
        height: controller.selectedUsers.isEmpty ? 0 : 80,
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          itemCount: controller.selectedUsers.length,
          itemBuilder: (context, index) {
            return FutureBuilder<DocumentSnapshot>(
              future: FirebaseFirestore.instance
                  .collection('users')
                  .doc(controller.selectedUsers[index])
                  .get(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return SizedBox(width: 60);
                final user = snapshot.data!.data() as Map<String, dynamic>?;
                if (user == null) return SizedBox(width: 60);

                return AnimatedSwitcher(
                  duration: Duration(milliseconds: 200),
                  child: Container(
                    key: ValueKey(controller.selectedUsers[index]),
                    width: 60,
                    padding: EdgeInsets.all(8),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            CircleAvatar(
                              radius: 20,
                              backgroundImage: user['profileImage'] != null
                                  ? NetworkImage(user['profileImage'])
                                  : null,
                              child: user['profileImage'] == null
                                  ? Text(
                                user['name']?[0] ?? '?',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 16),
                              )
                                  : null,
                            ),
                            Positioned(
                              right: -5,
                              top: -5,
                              child: GestureDetector(
                                onTap: () {
                                  controller.selectedUsers
                                      .remove(controller.selectedUsers[index]);
                                },
                                child: ScaleTransition(
                                  scale: AlwaysStoppedAnimation(1),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: Colors.red,
                                      shape: BoxShape.circle,
                                    ),
                                    padding: EdgeInsets.all(3),
                                    child: Icon(
                                      Icons.close,
                                      size: 12,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 4),
                        Expanded(
                          child: Text(
                            user['name'] ?? 'Unknown',
                            style: TextStyle(fontSize: 10),
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            maxLines: 1,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      );
    });
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Obx(() => TextField(
        controller: controller.searchController,
        decoration: InputDecoration(
          hintText: 'Search users...',
          prefixIcon: Icon(Icons.search),
          suffixIcon: controller.searchQuery.value.isNotEmpty
              ? IconButton(
            icon: Icon(Icons.clear),
            onPressed: () {
              controller.searchController.clear();
              controller.searchQuery.value = '';
            },
          )
              : null,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: Colors.grey),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: AppColor.secondaryColor),
          ),
          contentPadding:
          EdgeInsets.symmetric(vertical: 10, horizontal: 16),
        ),
        onChanged: (value) {
          controller.searchQuery.value = value.toLowerCase();
        },
      )),
    );
  }

  Widget _buildUserList() {
    return Expanded(
      child: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .where('uid', isNotEqualTo: controller.chatController.currentUserId)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(
              child: CircularProgressIndicator(
                color: AppColor.secondaryColor,
              ),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Error loading users',
                style: TextStyle(color: Colors.red),
              ),
            );
          }

          final users = snapshot.data!.docs.where((doc) {
            final user = doc.data() as Map<String, dynamic>;
            final name = user['name']?.toString().toLowerCase() ?? '';
            return doc.id != controller.chatController.currentUserId &&
                (controller.searchQuery.isEmpty ||
                    name.contains(controller.searchQuery.value));
          }).toList();

          if (users.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.group_off, size: 50, color: Colors.grey),
                  SizedBox(height: 16),
                  Text(
                    controller.searchQuery.isEmpty
                        ? 'No other users available'
                        : 'No matching users found',
                    style: TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            itemCount: users.length,
            itemBuilder: (context, index) {
              final user = users[index];
              final userData = user.data() as Map<String, dynamic>;
              return Obx(() {
                final isSelected = controller.selectedUsers.contains(user.id);
                return AnimatedContainer(
                  duration: Duration(milliseconds: 200),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundImage: userData['profileImage'] != null
                          ? NetworkImage(userData['profileImage'])
                          : null,
                      child: userData['profileImage'] == null
                          ? Text(
                        userData['name']?[0] ?? '?',
                        style: TextStyle(color: Colors.white),
                      )
                          : null,
                    ),
                    title: Text(userData['name'] ?? 'Unknown'),
                    subtitle: Text(userData['email'] ?? ''),
                    trailing: AnimatedSwitcher(
                      duration: Duration(milliseconds: 200),
                      transitionBuilder: (Widget child, Animation<double> animation) {
                        return ScaleTransition(scale: animation, child: child);
                      },
                      child: Icon(
                        isSelected ? Icons.check_circle : Icons.circle_outlined,
                        key: ValueKey<bool>(isSelected),
                        color: isSelected
                            ? AppColor.secondaryColor
                            : Colors.grey,
                      ),
                    ),
                    onTap: () => controller.toggleUserSelection(user.id),
                  ),
                );
              });
            },
          );
        },
      ),
    );
  }
}