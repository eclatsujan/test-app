import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'app_database.dart';

/// Opens the on-device [AppDatabase], storing the SQLite file in the app's
/// documents directory. Uses a [LazyDatabase] so the (async) path lookup only
/// runs when the database is first queried.
AppDatabase openAppDatabase({String fileName = 'cricket_scorer.sqlite'}) {
  final executor = LazyDatabase(() async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File(p.join(dir.path, fileName));
    return NativeDatabase.createInBackground(file);
  });
  return AppDatabase(executor);
}
