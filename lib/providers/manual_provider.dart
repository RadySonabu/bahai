import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../data/models/manual.dart';
import '../data/repositories/manual_repository.dart';
import '../services/manual_file_service.dart';
import '../services/notification_service.dart';
import 'user_provider.dart';

const _uuid = Uuid();

class ManualsNotifier extends AsyncNotifier<List<Manual>> {
  final _repo = ManualRepository.instance;
  final _fileService = ManualFileService.instance;

  @override
  Future<List<Manual>> build() async => _repo.getAll();

  Future<Manual> create({
    required String title,
    String? brand,
    String? modelNumber,
    String? linkedItemId,
    required ManualCategory category,
    DateTime? purchaseDate,
    DateTime? warrantyExpiryDate,
    String? notes,
    List<String>? tags,
  }) async {
    final activeUser = ref.read(activeUserProvider);
    final now = DateTime.now();
    final manual = Manual(
      id: _uuid.v4(),
      title: title,
      brand: brand,
      modelNumber: modelNumber,
      linkedItemId: linkedItemId,
      category: category,
      purchaseDate: purchaseDate,
      warrantyExpiryDate: warrantyExpiryDate,
      notes: notes,
      tags: tags ?? [],
      createdByUserId: activeUser?.id ?? 'unknown',
      createdAt: now,
      updatedAt: now,
    );
    await _repo.save(manual);
    state = AsyncData(_repo.getAll());
    if (warrantyExpiryDate != null) {
      await NotificationService().scheduleWarranty(
        itemId: 'manual_${manual.id}',
        itemName: manual.title,
        warrantyExpiry: warrantyExpiryDate,
      );
    }
    return manual;
  }

  Future<void> save(Manual manual) async {
    manual.updatedAt = DateTime.now();
    await _repo.save(manual);
    state = AsyncData(_repo.getAll());
    if (manual.warrantyExpiryDate != null) {
      await NotificationService().scheduleWarranty(
        itemId: 'manual_${manual.id}',
        itemName: manual.title,
        warrantyExpiry: manual.warrantyExpiryDate!,
      );
    }
  }

  Future<void> delete(String id) async {
    await _repo.deleteManual(id);
    await _fileService.deleteManualDir(id);
    state = AsyncData(_repo.getAll());
  }

  Future<ManualFile?> attachFile(
      Manual manual, File sourceFile, ManualFileType fileType) async {
    final size = await _fileService.getFileSize(sourceFile.path);
    if (_fileService.exceedsMaxSize(size)) return null;

    final storedPath =
        await _fileService.saveFile(sourceFile, manual.id);
    final mFile = ManualFile(
      id: _uuid.v4(),
      fileType: fileType,
      filePath: storedPath,
      fileName: sourceFile.path.split('/').last,
      fileSizeBytes: size,
      uploadedAt: DateTime.now(),
    );
    manual.files.add(mFile);
    await save(manual);
    return mFile;
  }

  Future<void> removeFile(Manual manual, String fileId) async {
    final file =
        manual.files.where((f) => f.id == fileId).firstOrNull;
    if (file != null) {
      await _fileService.deleteFile(file.filePath);
      manual.files.removeWhere((f) => f.id == fileId);
      await save(manual);
    }
  }

  Future<void> addWebLink(
      Manual manual, String url, String? label) async {
    manual.webLinks.add(ManualWebLink(
      id: _uuid.v4(),
      url: url,
      label: label,
      addedAt: DateTime.now(),
    ));
    await save(manual);
  }

  Future<void> removeWebLink(Manual manual, String linkId) async {
    manual.webLinks.removeWhere((l) => l.id == linkId);
    await save(manual);
  }
}

final manualsProvider =
    AsyncNotifierProvider<ManualsNotifier, List<Manual>>(
  ManualsNotifier.new,
);

/// Manuals linked to a specific item.
final manualsForItemProvider =
    Provider.family<List<Manual>, String>((ref, itemId) {
  final all = ref.watch(manualsProvider).valueOrNull ?? [];
  return all.where((m) => m.linkedItemId == itemId).toList();
});

/// Total manual count.
final manualCountProvider = Provider<int>((ref) {
  return ref.watch(manualsProvider).valueOrNull?.length ?? 0;
});
