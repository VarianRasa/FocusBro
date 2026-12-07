import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'platform_info.dart';

Future<bool> fileExists(String path) async {
  if (path.isEmpty) return false;
  return File(path).exists();
}

bool fileExistsSync(String path) {
  if (path.isEmpty) return false;
  return File(path).existsSync();
}

Future<int> fileLength(String path) async {
  if (path.isEmpty) return 0;
  final file = File(path);
  if (!await file.exists()) return 0;
  return file.length();
}

int fileLengthSync(String path) {
  if (path.isEmpty) return 0;
  final file = File(path);
  if (!file.existsSync()) return 0;
  return file.lengthSync();
}

Future<Uint8List?> readFileBytes(String path) async {
  if (path.isEmpty) return null;
  final file = File(path);
  if (!await file.exists()) return null;
  return file.readAsBytes();
}

Future<String?> readFileString(String path) async {
  if (path.isEmpty) return null;
  final file = File(path);
  if (!await file.exists()) return null;
  return file.readAsString();
}

Future<bool> writeBytesToFile(String path, Uint8List bytes) async {
  final file = File(path);
  await file.parent.create(recursive: true);
  await file.writeAsBytes(bytes, flush: true);
  return true;
}

Future<bool> writeStringToFile(String path, String content) async {
  final file = File(path);
  await file.parent.create(recursive: true);
  await file.writeAsString(content, flush: true);
  return true;
}

Future<bool> deleteFile(String path) async {
  if (path.isEmpty) return false;
  final file = File(path);
  if (!await file.exists()) return false;
  await file.delete();
  return true;
}

Future<bool> copyFile(String sourcePath, String destinationPath) async {
  final source = File(sourcePath);
  if (!await source.exists()) return false;
  final destination = File(destinationPath);
  await destination.parent.create(recursive: true);
  await source.copy(destinationPath);
  return true;
}

Future<bool> ensureDirectory(String path) async {
  final dir = Directory(path);
  if (!await dir.exists()) {
    await dir.create(recursive: true);
  }
  return true;
}

Future<String?> getDocumentsDirectoryPath() async {
  final dir = await getApplicationDocumentsDirectory();
  return dir.path;
}

Future<String?> getApplicationSupportDirectoryPath() async {
  final dir = await getApplicationSupportDirectory();
  return dir.path;
}

Future<String?> getTemporaryDirectoryPath() async {
  final dir = await getTemporaryDirectory();
  return dir.path;
}

Future<String?> getCacheDirectoryPath() async {
  final dir = await getApplicationCacheDirectory();
  return dir.path;
}

Future<String?> getDownloadsDirectoryPath() async {
  if (PlatformInfo.isDesktop) {
    final downloadsDir = await getDownloadsDirectory();
    if (downloadsDir != null) return downloadsDir.path;
  }
  if (PlatformInfo.isAndroid) {
    final androidDownload = Directory('/storage/emulated/0/Download');
    if (await androidDownload.exists()) {
      return androidDownload.path;
    }
    final externalDir = await getExternalStorageDirectory();
    if (externalDir != null) return externalDir.path;
  }
  final docsDir = await getApplicationDocumentsDirectory();
  return docsDir.path;
}

Future<int> getDirectoryFileCount(String path) async {
  final dir = Directory(path);
  if (!await dir.exists()) return 0;
  var count = 0;
  await for (final entity in dir.list(recursive: true, followLinks: false)) {
    if (entity is File) {
      count++;
    }
  }
  return count;
}

Future<int> getDirectorySizeBytes(String path) async {
  final dir = Directory(path);
  if (!await dir.exists()) return 0;
  var total = 0;
  await for (final entity in dir.list(recursive: true, followLinks: false)) {
    if (entity is File) {
      total += await entity.length();
    }
  }
  return total;
}

Future<void> clearDirectoryContents(String path) async {
  final dir = Directory(path);
  if (!await dir.exists()) return;
  await for (final entity in dir.list(followLinks: false)) {
    try {
      if (entity is File) {
        await entity.delete();
      } else if (entity is Directory) {
        await entity.delete(recursive: true);
      }
    } catch (_) {
      // Skip locked files.
    }
  }
}

String registerMemoryFile(String fileName, Uint8List bytes) => fileName;

Future<bool> saveOrDownloadBytes(
  Uint8List bytes,
  String fileName, {
  String mimeType = 'application/octet-stream',
  String? destinationPath,
}) async {
  final targetPath = destinationPath ??
      p.join(
        await getDownloadsDirectoryPath() ??
            (await getApplicationDocumentsDirectory()).path,
        fileName,
      );
  return writeBytesToFile(targetPath, bytes);
}

Future<void> shareBytesOrFile({
  Uint8List? bytes,
  String? filePath,
  required String fileName,
  String? mimeType,
  String? text,
  String? subject,
}) async {
  if (filePath != null && await fileExists(filePath)) {
    await Share.shareXFiles(
      [XFile(filePath, mimeType: mimeType, name: fileName)],
      text: text,
      subject: subject,
    );
    return;
  }

  if (bytes != null) {
    final tempDir = await getTemporaryDirectory();
    final tempPath = p.join(tempDir.path, fileName);
    await writeBytesToFile(tempPath, bytes);
    await Share.shareXFiles(
      [XFile(tempPath, mimeType: mimeType, name: fileName)],
      text: text,
      subject: subject,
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
  if (bytes != null) {
    return Image.memory(
      bytes,
      width: width,
      height: height,
      fit: fit,
      errorBuilder: errorBuilder,
    );
  }
  return Image.file(
    File(path),
    width: width,
    height: height,
    fit: fit,
    errorBuilder: errorBuilder,
  );
}
