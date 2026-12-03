import 'dart:typed_data';

import 'package:hive/hive.dart';
import 'package:vika_lib/vika_lib.dart';

class CompetitionNotFound implements Exception {
  CompetitionNotFound(this.id);

  final int id;
}

class CompetitionRepository {
  CompetitionRepository({
    required this.box,
    required this.media,
  });

  final Box<CompetitionModel> box;
  final CompetitionMediaStore media;

  List<CompetitionMinModel> list() {
    return box.values
        .map((competition) => CompetitionMinModel(id: competition.id, name: competition.name ?? ''))
        .toList();
  }

  CompetitionModel? find(int id) => box.get(id);

  Future<Uint8List> mediaArchive(int id) async {
    final competition = box.get(id);
    if (competition == null) {
      throw CompetitionNotFound(id);
    }
    return media.exportMedia(competition);
  }

  Future<void> save({
    required CompetitionModel competition,
    required Map<String, Uint8List> files,
  }) async {
    final stored = media.stripLegacy(competition);
    media.validateUpload(stored, files);
    await media.writeUploaded(files);
    await media.deleteUnlisted(stored);
    await box.put(stored.id, stored);
  }

  Future<void> delete(int id) async {
    if (!box.containsKey(id)) {
      throw CompetitionNotFound(id);
    }
    await box.delete(id);
    await media.deleteCompetition(id);
  }

  Future<void> deleteAll() async {
    await box.clear();
    await media.deleteAll();
  }
}
