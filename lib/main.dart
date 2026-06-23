import 'dart:io';

import 'package:flutter/material.dart';
// ignore: depend_on_referenced_packages
import 'package:flutter_riverpod/flutter_riverpod.dart' show ProviderScope;
import 'package:provider/provider.dart';
import 'xts_socket_service.dart';
import 'xts_interactive_service.dart';
import 'splash_screen.dart';

// Bypass SSL certificate validation — server uses self-signed cert (mirrors
// Postman's "SSL verification: OFF" setting).
class _XTSHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    return super.createHttpClient(context)
      ..badCertificateCallback = (cert, host, port) => true;
  }
}

void main() {
  HttpOverrides.global = _XTSHttpOverrides();
  runApp(
    const ProviderScope(
      child: _Root(),
    ),
  );
}

class _Root extends StatelessWidget {
  const _Root();

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<XTSSocketService>(create: (_) => XTSSocketService()),
        ChangeNotifierProvider<XTSInteractiveService>(create: (_) => XTSInteractiveService()),
      ],
      child: const XTSApp(),
      // XTSApp now starts at SplashScreen → navigates to HomePage after 2.6 s
    );
  }
}

class XTSApp extends StatelessWidget {
  const XTSApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'XTS Market Data',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1565C0)),
        useMaterial3: true,
      ),
      home: const SplashScreen(),
    );
  }
}
