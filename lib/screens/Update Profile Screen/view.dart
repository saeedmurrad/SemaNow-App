import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../controllers/Update Profile Controller/controller.dart';
import '../../utilis/colors.dart';

class UpdateProfileScreen extends StatefulWidget {
  @override
  _UpdateProfileScreenState createState() => _UpdateProfileScreenState();
}

class _UpdateProfileScreenState extends State<UpdateProfileScreen> {
  final UpdateProfileController controller = Get.put(UpdateProfileController());
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _emailController;
  Rx<File?> _tempSelectedImage = Rx<File?>(null);

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: controller.userModel.value?.name ?? '');
    _emailController = TextEditingController(text: controller.userModel.value?.email ?? '');
  }

  @override
  void dispose() {
    if (!controller.isUpdated.value) {
      controller.nameController.text = controller.userModel.value?.name ?? '';
      controller.emailController.text = controller.userModel.value?.email ?? '';
      controller.selectedImage.value = null;
    }
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        _tempSelectedImage.value = null;
        return true;
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          title: Text('Update Profile', style: GoogleFonts.poppins(color: Colors.white)),
          backgroundColor: AppColor.secondaryColor,
          iconTheme: const IconThemeData(color: Colors.white),
          actions: [
            IconButton(
              icon: Icon(Icons.refresh),
              onPressed: () {
                _nameController.text = controller.userModel.value?.name ?? '';
                _emailController.text = controller.userModel.value?.email ?? '';
                _tempSelectedImage.value = null;
                controller.selectedImage.value = null;
              },
            ),
          ],
        ),
        body: Obx(() {
          if (controller.userModel.value == null) {
            return const Center(child: CircularProgressIndicator());
          }

          return Stack(
            children: [
              SingleChildScrollView(
                padding: const EdgeInsets.all(20.0),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: GestureDetector(
                          onTap: () async {
                            await controller.pickImage();
                            if (controller.selectedImage.value != null) {
                              _tempSelectedImage.value = controller.selectedImage.value;
                            }
                          },
                          child: Obx(() {
                            final displayImage = _tempSelectedImage.value ?? controller.selectedImage.value;
                            return CircleAvatar(
                              radius: 60,
                              backgroundImage: displayImage != null
                                  ? FileImage(displayImage)
                                  : (controller.userModel.value!.profileImage.isNotEmpty
                                  ? NetworkImage(controller.userModel.value!.profileImage)
                                  : null),
                              backgroundColor: Colors.grey.shade200,
                              child: displayImage == null &&
                                  (controller.userModel.value!.profileImage.isEmpty)
                                  ? const Icon(Icons.camera_alt, size: 40, color: Colors.grey)
                                  : null,
                            );
                          }),
                        ),
                      ),
                      const SizedBox(height: 30),
                      Text('User Name',
                          style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.bold, color: AppColor.secondaryColor)),
                      TextFormField(
                        controller: _nameController,
                        decoration: InputDecoration(
                          hintText: 'Enter your name',
                          enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.grey)),
                          focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: AppColor.secondaryColor)),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Name is required';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 20),
                      Text('Email',
                          style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.bold, color: AppColor.secondaryColor)),
                      TextFormField(
                        controller: _emailController,
                        decoration: InputDecoration(
                          hintText: 'Enter your email',
                          enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.grey)),
                          focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: AppColor.secondaryColor)),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Email is required';
                          }
                          if (!GetUtils.isEmail(value)) {
                            return 'Please enter a valid email';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 100),
                    ],
                  ),
                ),
              ),
              Positioned(
                bottom: 20,
                left: 20,
                right: 20,
                child: Obx(() => SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColor.secondaryColor,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    onPressed: controller.isLoading.value
                        ? null
                        : () {
                      if (_formKey.currentState!.validate()) {
                        controller.nameController.text = _nameController.text;
                        controller.emailController.text = _emailController.text;
                        if (_tempSelectedImage.value != null) {
                          controller.selectedImage.value = _tempSelectedImage.value;
                        }
                        controller.updateUserData();
                      }
                    },
                    child: controller.isLoading.value
                        ? CircularProgressIndicator(color: Colors.white)
                        : Text("Update Profile",
                        style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
                  ),
                )),
              ),
            ],
          );
        }),
      ),
    );
  }
}