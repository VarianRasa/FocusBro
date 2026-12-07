import 'dart:convert';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:web/web.dart' as web;

final Map<String, Uint8List> _webMemoryFiles = <String, Uint8List>{};

Future<bool> fileExists(String path) async => _webMemoryFiles.containsKey(path);

bool fileExistsSync(String path) => _webMemoryFiles.containsKey(path);

Future<int> fileLength(String path) async => _webMemoryFiles[path]?.length ?? 0;

int fileLengthSync(String path) => _webMemoryFiles[path]?.length ?? 0;

Future<Uint8List?> readFileBytes(String path) async => _webMemoryFiles[path];

Future<String?> readFileString(String path) async {
  final bytes = _webMemoryFiles[path];
  if (bytes == null) return null;
  return utf8.decode(bytes, allowMalformed: true);
}

Future<bool> writeBytesToFile(String path, Uint8List bytes) async {
  _webMemoryFiles[path] = bytes;
  return true;
}

Future<bool> writeStringToFile(String path, String content) async {
  _webMemoryFiles[path] = Uint8List.fromList(utf8.encode(content));
  return true;
}

Future<bool> deleteFile(String path) async {
  return _webMemoryFiles.remove(path) != null;
}

Future<bool> copyFile(String sourcePath, String destinationPath) async {
  final bytes = _webMemoryFiles[sourcePath];
  if (bytes == null) return false;
  _webMemoryFiles[destinationPath] = Uint8List.fromList(bytes);
  return true;
}

Future<bool> ensureDirectory(String path) async => true;

Future<String?> getDocumentsDirectoryPath() async => null;

Future<String?> getApplicationSupportDirectoryPath() async => null;

Future<String?> getTemporaryDirectoryPath() async => null;

Future<String?> getCacheDirectoryPath() async => null;

Future<String?> getDownloadsDirectoryPath() async => null;

Future<int> getDirectoryFileCount(String path) async => 0;

Future<int> getDirectorySizeBytes(String path) async => 0;

Future<void> clearDirectoryContents(String path) async {}

String registerMemoryFile(String fileName, Uint8List bytes) {
  final key = 'web_memory://${DateTime.now().microsecondsSinceEpoch}/$fileName';
  _webMemoryFiles[key] = bytes;
  return key;
}

Future<bool> saveOrDownloadBytes(
  Uint8List bytes,
  String fileName, {
  String mimeType = 'application/octet-stream',
  String? destinationPath,
}) async {
  final blob = web.Blob(
    <JSAny>[bytes.toJS].toJS,
    web.BlobPropertyBag(type: mimeType),
  );
  final url = web.URL.createObjectURL(blob);
  final anchor = web.document.createElement('a') as web.HTMLAnchorElement
    ..href = url
    ..download = fileName
    ..style.display = 'none';
  web.document.body?.append(anchor);
  anchor.click();
  anchor.remove();
  web.URL.revokeObjectURL(url);
  return true;
}

Future<void> shareBytesOrFile({
  Uint8List? bytes,
  String? filePath,
  required String fileName,
  String? mimeType,
  String? text,
  String? subject,
}) async {
  final resolvedBytes =
      bytes ?? (filePath != null ? _webMemoryFiles[filePath] : null);
  if (resolvedBytes == null) {
    if (text != null && text.isNotEmpty) {
      await Share.share(text, subject: subject);
    }
    return;
  }

  try {
    await Share.shareXFiles(
      [XFile.fromData(resolvedBytes, mimeType: mimeType, name: fileName)],
      text: text,
      subject: subject,
    );
  } catch (_) {
    await saveOrDownloadBytes(
      resolvedBytes,
      fileName,
      mimeType: mimeType ?? 'application/octet-stream',
    );
  }
}

Widget buildLocalImage(
  String path, {
  Uint8List? bytes,
  double? width,
  double? height,
  BoxFit fit = BoxFit.cover,
  Widget Function(BuildContext, Object, StackTrace?)? errorBuilder,
}) {
  final resolvedBytes = bytes ?? _webMemoryFiles[path];
  if (resolvedBytes != null) {
    return Image.memory(
      resolvedBytes,
      width: width,
      height: height,
      fit: fit,
      errorBuilder: errorBuilder,
    );
  }
  if (path.startsWith('blob:') ||
      path.startsWith('http://') ||
      path.startsWith('https://') ||
      path.startsWith('data:')) {
    return Image.network(
      path,
      width: width,
      height: height,
      fit: fit,
      errorBuilder: errorBuilder,
    );
  }
  return errorBuilder != null
      ? Builder(
          builder: (context) => errorBuilder(
            context,
            UnsupportedError('Local image path unavailable on web: $path'),
            null,
          ),
        )
      : const SizedBox.shrink();
}
