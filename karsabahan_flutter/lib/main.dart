import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';

import 'data/database.dart';
import 'data/seed_data.dart';
import 'services/tokenizer.dart';
import 'services/tflite_service.dart';
import 'screens/project_list_screen.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark, // dark icons for light theme
  ));

  await _bootstrap();
  runApp(const KarsaBahanApp());
}

Future<void> _bootstrap() async {
  // Vocab for Tokenizer
  try {
    final vocabJson = await rootBundle.loadString('assets/vocab.json');
    Tokenizer.init(vocabJson);
  } catch (e) {
    debugPrint('[Bootstrap] Tokenizer: $e');
  }

  // TFLite (degrades gracefully — JW fallback always active)
  await TFLiteService.init();

  // Seed 70 reference items on first launch
  try {
    await seedIfNeeded();
  } catch (e) {
    debugPrint('[Bootstrap] Seed: $e');
  }

  debugPrint('[Bootstrap] AI:${TFLiteService.isReady} Tok:${Tokenizer.isReady}');
}

class KarsaBahanApp extends StatelessWidget {
  const KarsaBahanApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'KarsaBahan',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(), // ← LIGHT theme
      home: const ProjectListScreen(),
    );
  }
}
