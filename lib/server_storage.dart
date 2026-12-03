import 'dart:io';

import 'package:hive/hive.dart';
import 'package:vika_lib/vika_lib.dart';
import 'package:vika_server/competition_repository.dart';

class ServerStorage {
  ServerStorage._(this.repository);

  final CompetitionRepository repository;

  static ServerStorage? _instance;

  static Future<ServerStorage> open() async {
    final existing = _instance;
    if (existing != null) {
      return existing;
    }

    final hiveDirectory = Directory('data/hive');
    final filesDirectory = Directory('data/files');
    await hiveDirectory.create(recursive: true);
    await filesDirectory.create(recursive: true);

    Hive.init(hiveDirectory.path);
    _registerAdapters();
    final box = await Hive.openBox<CompetitionModel>('competitions');
    final storage = ServerStorage._(CompetitionRepository(
      box: box,
      media: CompetitionMediaStore(filesDirectory),
    ));
    _instance = storage;
    return storage;
  }

  static void _registerAdapters() {
    _register(1, CompetitionModelAdapter());
    _register(2, TeamClassModelAdapter());
    _register(3, TaskModelAdapter());
    _register(10, HiddenBriefingModelAdapter());
    _register(4, ActionModelAdapter());
    _register(5, ConditionModelAdapter());
    _register(6, UploadedFileModelAdapter());
  }

  static void _register<T>(int typeId, TypeAdapter<T> adapter) {
    if (!Hive.isAdapterRegistered(typeId)) {
      Hive.registerAdapter(adapter);
    }
  }
}
