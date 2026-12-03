import 'dart:io';

import 'package:dart_frog/dart_frog.dart';
import 'package:vika_server/competition_repository.dart';
import 'package:vika_server/server_storage.dart';

Future<Response> onRequest(RequestContext context, String id) async {
  final competitionId = int.tryParse(id);
  if (competitionId == null) {
    return Response.json(statusCode: HttpStatus.badRequest, body: {'message': 'Некорректный id'});
  }
  final repository = (await ServerStorage.open()).repository;
  switch (context.request.method) {
    case HttpMethod.get:
      final competition = repository.find(competitionId);
      if (competition == null) {
        return Response.json(statusCode: HttpStatus.notFound, body: {'message': 'Соревнование не найдено'});
      }
      return Response.json(body: competition.toJson());
    case HttpMethod.delete:
      try {
        await repository.delete(competitionId);
        return Response(statusCode: HttpStatus.noContent);
      } on CompetitionNotFound {
        return Response.json(statusCode: HttpStatus.notFound, body: {'message': 'Соревнование не найдено'});
      }
    default:
      return Response(statusCode: HttpStatus.methodNotAllowed);
  }
}
