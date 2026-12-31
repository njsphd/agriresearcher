import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'data/local/local_storage_service.dart';
import 'data/remote/firebase_service.dart';
import 'providers/app_providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final localStorage = LocalStorageService();
  await localStorage.init();

  final firebaseService = FirebaseService();
  await firebaseService.initialize();

  runApp(
    ProviderScope(
      overrides: [
        localStorageProvider.overrideWithValue(localStorage),
        firebaseServiceProvider.overrideWithValue(firebaseService),
      ],
      child: const AgriResearcherApp(),
    ),
  );
}
