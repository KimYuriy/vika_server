import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dart_frog/dart_frog.dart';
import 'package:vika_lib/vika_lib.dart';
import 'package:vika_server/competition_repository.dart';
import 'package:vika_server/server_storage.dart';

Future<Response> onRequest(RequestContext context) async {
  final repository = (await ServerStorage.open()).repository;
  switch (context.request.method) {
    case HttpMethod.get:
      return Response.json(body: repository.list().map((item) => item.toJson()).toList());
    case HttpMethod.post:
      return _upload(context, repository);
    case HttpMethod.delete:
      await repository.deleteAll();
      return Response(statusCode: HttpStatus.noContent);
    default:
      return Response(statusCode: HttpStatus.methodNotAllowed);
  }
}

Future<Response> _upload(RequestContext context, CompetitionRepository repository) async {
  try {
    final form = await context.request.formData();
    final rawCompetition = form.fields['competition'];
    if (rawCompetition == null || rawCompetition.isEmpty) {
      return Response.json(statusCode: HttpStatus.badRequest, body: {'message': 'Нет поля competition'});
    }
    final competition = CompetitionModel.fromJson(jsonDecode(rawCompetition) as Map<String, dynamic>);
    final files = <String, Uint8List>{};
    for (final entry in form.files.entries) {
      files[entry.key] = Uint8List.fromList(await entry.value.readAsBytes());
    }
    await repository.save(competition: competition, files: files);
    return Response.json(body: {'id': competition.id});
  } on FormatException catch (error) {
    return Response.json(statusCode: HttpStatus.badRequest, body: {'message': error.message});
  }
}
