import 'dart:io';

import 'package:dart_frog/dart_frog.dart';
import 'package:vika_server/competition_repository.dart';
import 'package:vika_server/server_storage.dart';

Future<Response> onRequest(RequestContext context, String id) async {
  if (context.request.method != HttpMethod.get) {
    return Response(statusCode: HttpStatus.methodNotAllowed);
  }
  final competitionId = int.tryParse(id);
  if (competitionId == null) {
    return Response.json(statusCode: HttpStatus.badRequest, body: {'message': 'Некорректный id'});
  }
  final repository = (await ServerStorage.open()).repository;
  try {
    final archive = await repository.mediaArchive(competitionId);
    return Response.bytes(
      body: archive,
      headers: {'content-type': 'application/zip'},
    );
  } on CompetitionNotFound {
    return Response.json(statusCode: HttpStatus.notFound, body: {'message': 'Соревнование не найдено'});
  }
}
