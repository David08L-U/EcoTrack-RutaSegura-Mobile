import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/material.dart';

import 'data/services/background_sync_service.dart';
import 'data/services/local_notification_service.dart';
import 'presentation/views/home_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  _configurarTelemetria();
  await LocalNotificationService.instance.initialize();
  await BackgroundSyncService.initializeAndSchedule();
  runApp(const MyApp());
}

void _configurarTelemetria() {
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    debugPrint(
      'Flutter error: ${details.exceptionAsString()}\n${details.stack}',
    );
  };

  PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint('Uncaught platform error: $error\n$stack');
    return true;
  };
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
        splashFactory: InkRipple.splashFactory,
      ),
      home: const HomePage(),
    );
  }
}
