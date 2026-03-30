import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:firebase_messaging/firebase_messaging.dart'
    hide NotificationSettings;
import 'notification_service.dart';
import 'screens/notification_details.dart';
import 'screens/notification_settings.dart';

// Simple logger
void _log(String s) => debugPrint('[HW34] $s');

Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  _log('Background message ${message.messageId}');
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  runApp(const MainApp());
}

class MainApp extends StatefulWidget {
  const MainApp({super.key});

  @override
  State<MainApp> createState() => _MainAppState();
}

class _MainAppState extends State<MainApp> {
  final GlobalKey<NavigatorState> _navKey = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();

    NotificationService().init((data) {
      _handlePayload(data);
    });

    // handle terminated state when app opened from notification
    FirebaseMessaging.instance.getInitialMessage().then((message) {
      if (message != null) {
        _log('getInitialMessage: ${message.messageId}');
        _handlePayload(message.data);
      }
    });
  }

  void _handlePayload(Map<String, dynamic> data) {
    _log('payload tapped: $data');
    if (data.containsKey('item_id')) {
      final id = data['item_id'].toString();
      // deep link: open specific item
      _navKey.currentState?.push(
        MaterialPageRoute(
          builder: (_) => NotificationDetails(data: {'item_id': id, ...data}),
        ),
      );
    } else {
      _navKey.currentState?.push(
        MaterialPageRoute(builder: (_) => NotificationDetails(data: data)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navKey,
      title: 'HW34 Notifications',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('HW34')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ElevatedButton(
              child: const Text('Notification Settings'),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const NotificationSettings()),
              ),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () async {
                // quick way to log tokens in Firestore for testing
                final tokens = await FirebaseFirestore.instance
                    .collection('device_tokens')
                    .get();
                _log('tokens snapshot: ${tokens.docs.length}');
              },
              child: const Text('Log tokens count'),
            ),
          ],
        ),
      ),
    );
  }
}
