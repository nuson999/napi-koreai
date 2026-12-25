import 'dart:convert';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:share_plus/share_plus.dart';

import '../strings.dart';

/// Everything that leaves or enters the app, always through a system dialog.
class Sharing {
  Future<String> version() async {
    final i = await PackageInfo.fromPlatform();
    return '${i.version} (${i.buildNumber})';
  }

  Future<void> report({
    required String id,
    required String text,
    required String note,
  }) async {
    await SharePlus.instance.share(
      ShareParams(
        text: S.reportBody(id, text, note.trim(), await version()),
        subject: S.report,
      ),
    );
  }

  Future<void> saveBackup(String json, DateTime now) async {
    final day = now.toIso8601String().substring(0, 10);
    final name = 'napi-koreai-$day.json';
    await SharePlus.instance.share(
      ShareParams(
        files: [
          XFile.fromData(
            utf8.encode(json),
            mimeType: 'application/json',
            name: name,
          ),
        ],
        fileNameOverrides: [name],
      ),
    );
  }

  /// The chosen file's text, or null when nothing was picked.
  Future<String?> pickBackup() async {
    final f = await openFile(
      acceptedTypeGroups: [
        // Android providers often label a .json file as plain text or binary.
        const XTypeGroup(
          label: 'JSON',
          extensions: ['json'],
          mimeTypes: kIsWeb
              ? ['application/json']
              : ['application/json', 'text/plain', 'application/octet-stream'],
        ),
      ],
    );
    if (f == null) return null;
    // Android content URIs give no reliable path, so decode the bytes. Broken
    // UTF-8 becomes a FormatException, which the caller already handles.
    return utf8.decode(await f.readAsBytes());
  }
}
