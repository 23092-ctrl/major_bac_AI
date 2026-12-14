import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:majorbac/updates.dart';

void main() {
  test('lesson updates: newer and valid only', () async {
    final pages = <String, String>{
      '/new': '{"_version": 300, "functions": [{"id": "x", "explain": {"fr": "a"}, "exercises": []}]}',
      '/same': '{"_version": 200, "functions": []}',
      '/bad': '{"_version": 400, "functions": [{"no": "id"}]}',
      '/junk': '<html>',
    };
    final server = await HttpServer.bind('127.0.0.1', 0);
    server.listen((r) {
      final body = pages[r.uri.path];
      r.response.statusCode = body == null ? 404 : 200;
      r.response.write(body ?? '');
      r.response.close();
    });
    final base = 'http://127.0.0.1:${server.port}';
    final out = File('${Directory.systemTemp.createTempSync().path}/lessons.json');
    expect(await updateLessons(200, url: '$base/new', into: out), UpdateResult.updated);
    expect(out.readAsStringSync(), contains('"_version": 300'));
    expect(await updateLessons(200, url: '$base/same', into: out), UpdateResult.upToDate);
    expect(await updateLessons(200, url: '$base/bad', into: out), UpdateResult.invalid);
    expect(await updateLessons(200, url: '$base/junk', into: out), UpdateResult.invalid);
    expect(await updateLessons(200, url: '$base/missing', into: out), UpdateResult.none);
    expect(await updateLessons(200, url: 'http://127.0.0.1:1/x', into: out), UpdateResult.offline);
    // Only the valid newer one was kept.
    expect(out.readAsStringSync(), contains('"_version": 300'));
    await server.close();
  });
}
