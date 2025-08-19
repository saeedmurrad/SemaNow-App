import 'dart:io';
import 'package:chatapp/screens/Home%20Screen/view.dart';
import 'package:chatapp/screens/Messages%20Screen/view.dart';
import 'package:chatapp/screens/Splash%20Screen/view.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:hive/hive.dart';
import 'package:path_provider/path_provider.dart';
import 'controllers/Chat Conroller/controller.dart';
import 'controllers/Group Controller/group_binding.dart';
import 'controllers/Sign Up Auth Controller/controller.dart';
import 'controllers/services/Notification Services/services.dart';

// Add MethodChannel initialization here
const MethodChannel _channel = MethodChannel('semanow_channel');
Future<void> _scanFile(String path, {String? mimeType}) async {
  try {
    await _channel.invokeMethod('scanFile', {
      'path': path,
      'mimeType': mimeType ?? 'image/*',
    });
  } on PlatformException catch (e) {
    debugPrint("Failed to scan file: '${e.message}'.");
  }
}

// FCM background handler
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  print("Handling a background message: ${message.messageId}");
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Firebase initialization
  if (Platform.isIOS) {
    await Firebase.initializeApp(
      options: const FirebaseOptions(
        apiKey: 'AIzaSyDKC52dSScrHPDjF-PC9Jn4r_oC0ePZRxk',
        appId: '1:916028764510:ios:2ff229942f87954dfd5fcf',
        messagingSenderId: '916028764510',
        projectId: 'semanow-e4fa5',
        storageBucket: 'semanow-e4fa5.firebasestorage.app',
        iosBundleId: 'com.chatapp.semanow',
      ),
    );
  } else {
    await Firebase.initializeApp();
  }

  // iOS: Request notification permissions & set foreground options
  await FirebaseMessaging.instance.requestPermission(
    alert: true,
    badge: true,
    sound: true,
  );

  await FirebaseMessaging.instance.setForegroundNotificationPresentationOptions(
    alert: true,
    badge: true,
    sound: true,
  );

  // Initialize notification service
  await LocalNotificationService.initialize();

  // Background FCM handler
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

  // Hive initialization
  final directory = await getApplicationDocumentsDirectory();
  Hive.init(directory.path);

  // Controllers
  Get.put(AuthController());
  AuthController.instance.getToken();
  Get.put(ChatController());

  // Setup FCM listeners
  setupFCMListeners();

  runApp(const MyApp());
}

void setupFCMListeners() {
  // Terminated state
  FirebaseMessaging.instance.getInitialMessage().then((message) {
    if (message != null) {
      _handleNotificationClick(message);
    }
  });

  // Background state
  FirebaseMessaging.onMessageOpenedApp.listen((message) {
    _handleNotificationClick(message);
  });

  // Foreground state
  FirebaseMessaging.onMessage.listen((message) {
    if (message.notification != null) {
      LocalNotificationService.createAndDisplayChatNotification(message);
    }
  });
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      navigatorKey: Get.key,
      initialBinding: GroupBinding(),
      debugShowCheckedModeBanner: false,
      home: AuthChecker(),
    );
  }
}

class AuthChecker extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasData) {
          return ChatScreen();
        }
        return SplashScreen();
      },
    );
  }
}

Future<void> _handleNotificationClick(RemoteMessage message) async {
  final data = message.data;
  final chatRoomId = data['chatRoomId'];
  final isGroup = data['isGroup'] == 'true';
  final groupName = data['groupName'];
  final senderId = data['senderId'];

  if (chatRoomId == null) return;

  if (isGroup) {
    final groupDoc = await FirebaseFirestore.instance
        .collection('chats')
        .doc(chatRoomId)
        .get();

    if (!groupDoc.exists) return;

    final name = groupName ?? groupDoc['name'] ?? 'Group';
    final avatar = groupDoc['avatar'] ?? '';
    final adminId = groupDoc['adminId'] ?? '';

    Get.to(
      () => MessageScreen(
        chatRoomId: chatRoomId,
        name: name,
        avatar: avatar,
        userID: '',
        isGroup: true,
        adminId: adminId,
      ),
    );
  } else {
    String name = 'User';
    String avatar = '';

    if (senderId != null) {
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(senderId)
          .get();

      if (userDoc.exists) {
        name = userDoc['name'] ?? name;
        avatar = userDoc['avatar'] ?? avatar;
      }
    }

    Get.to(
      () => MessageScreen(
        chatRoomId: chatRoomId,
        name: name,
        avatar: avatar,
        userID: senderId,
        isGroup: false,
      ),
    );
  }
}
