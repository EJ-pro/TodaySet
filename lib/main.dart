import 'package:flutter/material.dart';

import 'app.dart';
import 'data/db/database.dart';
import 'data/db/drift_repository.dart';
import 'data/repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final repository = DriftRepository(AppDatabase());
  StoredData? stored;
  try {
    stored = await repository.load();
  } catch (error, stack) {
    // Start with defaults rather than not starting at all. Nothing is
    // deleted: saved rows stay in the database for a later fix.
    debugPrint('TodaySet: could not load saved data: $error\n$stack');
  }
  runApp(TodaySetApp(repository: repository, stored: stored));
}
