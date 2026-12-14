// Online mode, optional: the app works fully offline; with a connection it can download
// newer lessons published in the project's repository. Nothing about the student is sent.

import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

const lessonsUrl = 'https://raw.githubusercontent.com/23092-ctrl/major_bac_AI/main/app/assets/lessons.json';

int lessonsVersion(Map<String, dynamic> m) => (m['_version'] as num?)?.toInt() ?? 0;

Future<File> _file() async => File('${(await getApplicationSupportDirectory()).path}/lessons.json');

/// The lessons downloaded earlier, if any and readable.
Future<Map<String, dynamic>?> downloadedLessons() async {
  try {
    final f = await _file();
    if (!f.existsSync()) return null;
    return jsonDecode(await f.readAsString()) as Map<String, dynamic>;
  } catch (_) {
    return null;
  }
}

enum UpdateResult { updated, upToDate, offline, invalid, none }

/// Downloads the published lessons and keeps them if they are valid and newer than [current].
Future<UpdateResult> updateLessons(int current, {String url = lessonsUrl, File? into}) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
  try {
    final req = await client.getUrl(Uri.parse(url));
    final res = await req.close().timeout(const Duration(seconds: 30));
    if (res.statusCode == 404) return UpdateResult.none;
    if (res.statusCode != 200) return UpdateResult.offline;
    // The lessons weigh ~350 KB: anything far bigger is not them.
    const cap = 5 * 1024 * 1024;
    if (res.contentLength > cap) return UpdateResult.invalid;
    final bytes = <int>[];
    await for (final chunk in res.timeout(const Duration(seconds: 30))) {
      bytes.addAll(chunk);
      if (bytes.length > cap) return UpdateResult.invalid;
    }
    final body = utf8.decode(bytes, allowMalformed: false);
    final Map<String, dynamic> m;
    try {
      m = jsonDecode(body) as Map<String, dynamic>;
      // Every chapter must be a list of lessons with the fields the app reads.
      for (final e in m.entries.where((e) => !e.key.startsWith('_'))) {
        for (final l in e.value as List) {
          final x = l as Map<String, dynamic>;
          if (x['id'] is! String || x['explain'] is! Map || x['exercises'] is! List) return UpdateResult.invalid;
        }
      }
    } catch (_) {
      return UpdateResult.invalid;
    }
    if (lessonsVersion(m) <= current) return UpdateResult.upToDate;
    await (into ?? await _file()).writeAsString(body);
    return UpdateResult.updated;
  } catch (_) {
    return UpdateResult.offline;
  } finally {
    client.close();
  }
}
