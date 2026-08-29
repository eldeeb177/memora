import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/services/persistence_service.dart';
import 'features/home/presentation/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
 
  if (!kIsWeb) {
    MobileAds.instance.initialize();
  }
  final prefs = await SharedPreferences.getInstance();

  runApp(
    ProviderScope(
      overrides: [
        persistenceServiceProvider.overrideWith((ref) => PersistenceService(prefs)),
      ],
      child: const MyApp(),
    ),
  );
  
}



class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Matching Puzzle',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const SplashScreen(),
    );
  }
}