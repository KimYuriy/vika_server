import 'dart:io';
import 'dart:typed_data';

import 'package:hive/hive.dart';
import 'package:test/test.dart';
import 'package:vika_lib/vika_lib.dart';
import 'package:vika_server/competition_repository.dart';

void main() {
  late Directory root;
  late Box<CompetitionModel> box;
  late CompetitionRepository repository;

  setUpAll(() {
    _register(1, CompetitionModelAdapter());
    _register(2, TeamClassModelAdapter());
    _register(3, TaskModelAdapter());
    _register(10, HiddenBriefingModelAdapter());
    _register(4, ActionModelAdapter());
    _register(5, ConditionModelAdapter());
    _register(6, UploadedFileModelAdapter());
  });

  setUp(() async {
    root = await Directory.systemTemp.createTemp('vika_srv_');
    Hive.init('${root.path}/hive');
    box = await Hive.openBox<CompetitionModel>('competitions');
    repository = CompetitionRepository(
      box: box,
      media: CompetitionMediaStore(Directory('${root.path}/files')),
    );
  });

  tearDown(() async {
    await box.close();
    await Hive.deleteBoxFromDisk('competitions');
    if (await root.exists()) {
      await root.delete(recursive: true);
    }
  });

  test('save stores the model and file bytes', () async {
    final competition = _competition(path: '15/media/4.jpg');
    await repository.save(
      competition: competition,
      files: {'15/media/4.jpg': Uint8List.fromList([1, 2, 3])},
    );

    expect(repository.list(), [const CompetitionMinModel(id: 15, name: 'Старт')]);
    expect(repository.find(15)?.teamClasses.single.tasks.single.images.single.relativePath, '15/media/4.jpg');
    expect(await File('${root.path}/files/15/media/4.jpg').readAsBytes(), [1, 2, 3]);

    final archive = await repository.mediaArchive(15);
    final restored = CompetitionMediaStore(Directory('${root.path}/restored'));
    await restored.unpack(archive);
    expect(await File('${root.path}/restored/15/media/4.jpg').readAsBytes(), [1, 2, 3]);
  });

  test('a second save drops files that left the model', () async {
    await repository.save(
      competition: _competition(path: '15/media/4.jpg'),
      files: {'15/media/4.jpg': Uint8List.fromList([1])},
    );
    final replacement = CompetitionModel(
      id: 15,
      name: 'Старт',
      teamClasses: [
        TeamClassModel(
          id: 1,
          name: 'А',
          accessCode: '111111',
          tasks: [TaskModel(id: 2)],
        ),
      ],
    );
    await repository.save(competition: replacement, files: {});
    expect(await File('${root.path}/files/15/media/4.jpg').exists(), isFalse);
    expect(repository.find(15)?.teamClasses.single.tasks.single.images, isEmpty);
  });

  test('invalid upload does not replace the stored competition', () async {
    await repository.save(
      competition: _competition(path: '15/media/4.jpg'),
      files: {'15/media/4.jpg': Uint8List.fromList([1])},
    );
    expect(
      () => repository.save(
        competition: _competition(path: '15/media/4.jpg'),
        files: {'15/media/9.jpg': Uint8List.fromList([9])},
      ),
      throwsFormatException,
    );
    expect(await File('${root.path}/files/15/media/4.jpg').exists(), isTrue);
  });

  test('delete removes the box entry and the file directory', () async {
    await repository.save(
      competition: _competition(path: '15/media/4.jpg'),
      files: {'15/media/4.jpg': Uint8List.fromList([1])},
    );
    await repository.delete(15);
    expect(repository.find(15), isNull);
    expect(await Directory('${root.path}/files/15').exists(), isFalse);
    expect(() => repository.delete(15), throwsA(isA<CompetitionNotFound>()));
  });
}

CompetitionModel _competition({required String path}) {
  return CompetitionModel(
    id: 15,
    name: 'Старт',
    teamClasses: [
      TeamClassModel(
        id: 1,
        name: 'А',
        accessCode: '111111',
        tasks: [
          TaskModel(
            id: 2,
            images: [UploadedFileModel(id: 4, name: 'photo.jpg', relativePath: path)],
          ),
        ],
      ),
    ],
  );
}

void _register<T>(int typeId, TypeAdapter<T> adapter) {
  if (!Hive.isAdapterRegistered(typeId)) {
    Hive.registerAdapter(adapter);
  }
}
