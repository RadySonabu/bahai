import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class ManualFileService {
  ManualFileService._();
  static final ManualFileService instance = ManualFileService._();

  static const int maxFileSizeBytes = 50 * 1024 * 1024; // 50MB

  Future<Directory> _manualDir(String manualId) async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docs.path, 'manuals', manualId));
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  /// Copy [sourceFile] into the app documents directory under
  /// /manuals/{manualId}/{filename}.
  /// Returns the stored absolute path.
  Future<String> saveFile(File sourceFile, String manualId) async {
    final dir = await _manualDir(manualId);
    final dest = File(p.join(dir.path, p.basename(sourceFile.path)));
    await sourceFile.copy(dest.path);
    return dest.path;
  }

  Future<void> deleteFile(String filePath) async {
    try {
      final f = File(filePath);
      if (await f.exists()) await f.delete();
    } catch (_) {}
  }

  Future<int> getFileSize(String filePath) async {
    try {
      final f = File(filePath);
      if (await f.exists()) return await f.length();
    } catch (_) {}
    return 0;
  }

  bool exceedsMaxSize(int bytes) => bytes > maxFileSizeBytes;

  /// Clean up all files for a deleted manual.
  Future<void> deleteManualDir(String manualId) async {
    try {
      final docs = await getApplicationDocumentsDirectory();
      final dir =
          Directory(p.join(docs.path, 'manuals', manualId));
      if (await dir.exists()) {
        await dir.delete(recursive: true);
      }
    } catch (_) {}
  }
}
