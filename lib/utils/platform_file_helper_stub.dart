import 'dart:typed_data';

import 'package:flutter/material.dart';

Future<bool> fileExists(String path) async => false;

bool fileExistsSync(String path) => false;

Future<int> fileLength(String path) async => 0;

int fileLengthSync(String path) => 0;

Future<Uint8List?> readFileBytes(String path) async => null;

Future<String?> readFileString(String path) async => null;

Future<bool> writeBytesToFile(String path, Uint8List bytes) async => false;

Future<bool> writeStringToFile(String path, String content) async => false;

Future<bool> deleteFile(String path) async => false;

Future<bool> copyFile(String sourcePath, String destinationPath) async => false;

Future<bool> ensureDirectory(String path) async => false;

Future<String?> getDocumentsDirectoryPath() async => null;

Future<String?> getApplicationSupportDirectoryPath() async => null;

Future<String?> getTemporaryDirectoryPath() async => null;

Future<String?> getCacheDirectoryPath() async => null;

Future<String?> getDownloadsDirectoryPath() async => null;

Future<int> getDirectoryFileCount(String path) async => 0;

Future<int> getDirectorySizeBytes(String path) async => 0;

Future<void> clearDirectoryContents(String path) async {}

String registerMemoryFile(String fileName, Uint8List bytes) => fileName;

Future<bool> saveOrDownloadBytes(
  Uint8List bytes,
  String fileName, {
  String mimeType = 'application/octet-stream',
  String? destinationPath,
}) async =>
    false;

Future<void> shareBytesOrFile({
  Uint8List? bytes,
  String? filePath,
  required String fileName,
  String? mimeType,
  String? text,
  String? subject,
}) async {}

Widget buildLocalImage(
  String path, {
  Uint8List? bytes,
  double? width,
  double? height,
  BoxFit fit = BoxFit.cover,
  Widget Function(BuildContext, Object, StackTrace?)? errorBuilder,
}) {
  return errorBuilder != null
      ? Builder(
          builder: (context) => errorBuilder(
            context,
            UnsupportedError('Image loading is unavailable'),
            null,
          ),
        )
      : const SizedBox.shrink();
}
