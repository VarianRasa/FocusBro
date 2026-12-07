import 'dart:typed_data';

import 'package:flutter/widgets.dart';

import 'platform_file_helper_stub.dart'
    if (dart.library.io) 'platform_file_helper_io.dart'
    if (dart.library.js_interop) 'platform_file_helper_web.dart' as impl;

class PlatformFileHelper {
  const PlatformFileHelper._();

  static Future<bool> fileExists(String path) => impl.fileExists(path);

  static bool fileExistsSync(String path) => impl.fileExistsSync(path);

  static Future<int> fileLength(String path) => impl.fileLength(path);

  static int fileLengthSync(String path) => impl.fileLengthSync(path);

  static Future<Uint8List?> readFileBytes(String path) =>
      impl.readFileBytes(path);

  static Future<String?> readFileString(String path) =>
      impl.readFileString(path);

  static Future<bool> writeBytesToFile(String path, Uint8List bytes) =>
      impl.writeBytesToFile(path, bytes);

  static Future<bool> writeStringToFile(String path, String content) =>
      impl.writeStringToFile(path, content);

  static Future<bool> deleteFile(String path) => impl.deleteFile(path);

  static Future<bool> copyFile(String sourcePath, String destinationPath) =>
      impl.copyFile(sourcePath, destinationPath);

  static Future<bool> ensureDirectory(String path) =>
      impl.ensureDirectory(path);

  static Future<String?> getDocumentsDirectoryPath() =>
      impl.getDocumentsDirectoryPath();

  static Future<String?> getApplicationSupportDirectoryPath() =>
      impl.getApplicationSupportDirectoryPath();

  static Future<String?> getTemporaryDirectoryPath() =>
      impl.getTemporaryDirectoryPath();

  static Future<String?> getCacheDirectoryPath() =>
      impl.getCacheDirectoryPath();

  static Future<String?> getDownloadsDirectoryPath() =>
      impl.getDownloadsDirectoryPath();

  static Future<int> getDirectoryFileCount(String path) =>
      impl.getDirectoryFileCount(path);

  static Future<int> getDirectorySizeBytes(String path) =>
      impl.getDirectorySizeBytes(path);

  static Future<void> clearDirectoryContents(String path) =>
      impl.clearDirectoryContents(path);

  static String registerMemoryFile(String fileName, Uint8List bytes) =>
      impl.registerMemoryFile(fileName, bytes);

  static Future<bool> saveOrDownloadBytes(
    Uint8List bytes,
    String fileName, {
    String mimeType = 'application/octet-stream',
    String? destinationPath,
  }) =>
      impl.saveOrDownloadBytes(
        bytes,
        fileName,
        mimeType: mimeType,
        destinationPath: destinationPath,
      );

  static Future<void> shareBytesOrFile({
    Uint8List? bytes,
    String? filePath,
    required String fileName,
    String? mimeType,
    String? text,
    String? subject,
  }) =>
      impl.shareBytesOrFile(
        bytes: bytes,
        filePath: filePath,
        fileName: fileName,
        mimeType: mimeType,
        text: text,
        subject: subject,
      );

  static Widget buildLocalImage(
    String path, {
    Uint8List? bytes,
    double? width,
    double? height,
    BoxFit fit = BoxFit.cover,
    Widget Function(BuildContext, Object, StackTrace?)? errorBuilder,
  }) =>
      impl.buildLocalImage(
        path,
        bytes: bytes,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: errorBuilder,
      );
}
