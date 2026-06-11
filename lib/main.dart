import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:firebase_core/firebase_core.dart';
import 'screens/splash_screen.dart';
import 'screens/event_list_screen.dart';
import 'screens/login_screen.dart';
import 'screens/register_screen.dart';
import 'screens/role_dashboard.dart';
import 'screens/event_detail_screen.dart';
import 'screens/exhibitor/exhibitor_main_screen.dart';
import 'screens/organizer/organizer_main_screen.dart';
import 'screens/admin/admin_main_screen.dart';
import 'models/user_model.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Platform‑specific Firebase initialization
  if (kIsWeb) {
    await Firebase.initializeApp(
      options: const FirebaseOptions(
          apiKey: "AIzaSyAtHOM2Ma3Ym2mMOcx_5jEGj-e2Byti6ag",
          authDomain: "exhibitionboothmanagemen-53cb6.firebaseapp.com",
          projectId: "exhibitionboothmanagemen-53cb6",
          storageBucket: "exhibitionboothmanagemen-53cb6.firebasestorage.app",
          messagingSenderId: "739246810623",
          appId: "1:739246810623:web:e92ac06fa7dc99563db3ca"
      ),
    );
  } else {
    // Android / iOS: use the default configuration from google-services.json / GoogleService-Info.plist
    await Firebase.initializeApp();
  }

  runApp(const TradeShowApp());
}

class TradeShowApp extends StatelessWidget {
  const TradeShowApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Trade Show Manager',
      theme: ThemeData(primarySwatch: Colors.blue, useMaterial3: true),
      initialRoute: '/splash',
      onGenerateRoute: (settings) {
        switch (settings.name) {
          case '/splash':
            return MaterialPageRoute(builder: (_) => const SplashScreen());
          case '/':
            return MaterialPageRoute(builder: (_) => const EventListScreen());
          case '/login':
            return MaterialPageRoute(builder: (_) => const LoginScreen());
          case '/register':
            return MaterialPageRoute(builder: (_) => const RegisterScreen());
          case '/eventDetail':
            final args = settings.arguments;
            if (args == null || args is! String) {
              return MaterialPageRoute(builder: (_) => const EventListScreen());
            }
            return MaterialPageRoute(
              builder: (_) => EventDetailScreen(eventId: args),
            );
          case '/exhibitor':
            return MaterialPageRoute(
              builder: (_) => RoleDashboard(role: UserRole.exhibitor),
            );
          case '/organizer':
            return MaterialPageRoute(
              builder: (_) => RoleDashboard(role: UserRole.organizer),
            );
          case '/admin':
            return MaterialPageRoute(
              builder: (_) => RoleDashboard(role: UserRole.admin),
            );
          default:
            return MaterialPageRoute(builder: (_) => const SplashScreen());
        }
      },
      debugShowCheckedModeBanner: false,
    );
  }
}