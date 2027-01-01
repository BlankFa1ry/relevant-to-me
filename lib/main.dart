import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'data/database.dart';
import 'providers.dart';
import 'services/app_services.dart';
import 'services/keystore.dart';
import 'ui/app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    systemNavigationBarColor: Color(0xFFFFFEFA),
    systemNavigationBarIconBrightness: Brightness.dark,
  ));
  final db = AppDatabase();
  final services = AppServices(db: db, keyStore: SecureKeyStore());
  runApp(ProviderScope(
    overrides: [appServicesProvider.overrideWithValue(services)],
    child: const RelevanceApp(),
  ));
}