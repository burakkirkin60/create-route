import 'dart:convert';
import 'dart:io';

import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;

Future<void> main() async {
  final host = Platform.environment['HOST'] ?? '127.0.0.1';
  final port = int.tryParse(Platform.environment['PORT'] ?? '') ?? 8080;
  final handler = const Pipeline()
      .addMiddleware(logRequests())
      .addHandler(_router);

  final server = await shelf_io.serve(handler, host, port);
  stdout.writeln(
    'Create Route API listening on http://${server.address.host}:${server.port}',
  );
}

Response _router(Request request) {
  final path = request.url.pathSegments.join('/');

  if (request.method == 'GET' && path == 'health') {
    return Response.ok(
      jsonEncode({'status': 'ok'}),
      headers: const {'content-type': 'application/json; charset=utf-8'},
    );
  }

  return Response.notFound(
    jsonEncode({'error': 'not_found'}),
    headers: const {'content-type': 'application/json; charset=utf-8'},
  );
}
