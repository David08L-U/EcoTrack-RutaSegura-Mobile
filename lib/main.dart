import 'package:flutter/material.dart';

import 'data/services/background_sync_service.dart';
import 'data/services/local_notification_service.dart';
import 'presentation/views/home_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await LocalNotificationService.instance.initialize();
  await BackgroundSyncService.initializeAndSchedule();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'EcoTrack · Ruta Segura',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF176B46)),
        scaffoldBackgroundColor: const Color(0xFFF4F7F2),
      ),
      home: const HomePage(),
    );
  }
}
