import 'package:chatapp/controllers/Sign%20Up%20Auth%20Controller/controller.dart';
import 'package:chatapp/screens/Splash%20Screen/view.dart';
import '../../utilis/colors.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import '../About Us Screen/view.dart';
import '../New Chat Screen/view.dart';
import '../Privacy Policy Screen/view.dart';
import '../Update Profile Screen/view.dart';
import '../../controllers/User Profile Controller/controller.dart';
import '../../model/User Model/model.dart';
import 'package:share_plus/share_plus.dart';

class SettingsScreen extends StatelessWidget {
  final ProfileController profileController = Get.put(ProfileController());
  final controller = Get.put(AuthController());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: AppColor.secondaryColor,
        title: Text(
          'Settings',
          style: GoogleFonts.poppins(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        centerTitle: true,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () {
            Navigator.pop(context);
          },
        ),
      ),
      body: Column(
        children: [
          FutureBuilder<UserModel>(
            future: profileController.getUserInfo(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return _buildProfileSection(
                  profileImage: "",
                  name: "Loading...",
                  email: "",
                );
              }
              if (!snapshot.hasData || snapshot.hasError) {
                return _buildProfileSection(
                  profileImage: "",
                  name: "User not found",
                  email: "",
                );
              }

              UserModel user = snapshot.data!;
              return _buildProfileSection(
                profileImage: user.profileImage,
                name: user.name,
                email: user.email,
              );
            },
          ),
          SizedBox(height: 10),
          Expanded(
            child: ListView(
              children: [
                _buildSettingsOption(
                  Icons.person,
                  'Account',
                  'Update Profile',
                      () {
                    Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => UpdateProfileScreen(),
                        ));
                  },
                ),
                _buildSettingsOption(
                  Icons.chat,
                  'Chat',
                  'Contacts on Semanow',
                      () {
                    Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => NewChatScreen(),
                        ));
                  },
                ),
                _buildSettingsOption(
                  Icons.info,
                  'About Us',
                  'Our Story, Mission, and Values',
                      () {
                    Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => AboutUsScreen(),
                        ));
                  },
                ),
                _buildSettingsOption(
                  Icons.privacy_tip,
                  'Privacy Policy',
                  'Your Data, Your Trust, Our Priority',
                      () {
                    Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => PrivacyPolicyScreen(),
                        ));
                  },
                ),
                _buildSettingsOption(
                  Icons.person_add_alt_1,
                  'Invite a friend',
                  '',
                      () {
                    _inviteFriend();
                  },
                ),
                _buildSettingsOption(
                  Icons.logout,
                  'Log Out',
                  '',
                      () {
                    controller.logout();
                  },
                ),
                _buildSettingsOption(
                  Icons.delete,
                  'Delete my Account',
                  '',
                      () {},
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileSection({
    required String profileImage,
    required String name,
    required String email,
  }) {
    return Container(
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(20),
          bottomRight: Radius.circular(20),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.shade200,
            blurRadius: 5,
            spreadRadius: 2,
          )
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 35,
            backgroundImage: profileImage.isNotEmpty
                ? NetworkImage(profileImage)
                : AssetImage("assets/default_avatar.png") as ImageProvider,
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                SizedBox(height: 4),
                Text(
                  email,
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    color: Colors.grey,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          Spacer(),
        ],
      ),
    );
  }

  Widget _buildSettingsOption(
      IconData icon, String title, String subtitle, VoidCallback onTap) {
    return ListTile(
      leading: Icon(icon, color: Colors.black54, size: 28),
      title: Text(
        title,
        style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w500),
      ),
      subtitle: subtitle.isNotEmpty
          ? Text(
        subtitle,
        style: GoogleFonts.poppins(fontSize: 14, color: Colors.grey),
      )
          : null,
      trailing: Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
      onTap: onTap,
    );
  }

  void _inviteFriend() {
    const String playStoreUrl = "https://play.google.com/store/apps/details?id=com.technology.chatapp";
    const String message = "Hey! Check out this amazing chat app SemaNow. Download it from:\n$playStoreUrl";

    Share.share(message, subject: "Join me on SemaNow!");
  }
}