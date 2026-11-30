import 'dart:typed_data';

import 'package:appwrite/appwrite.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/config/appwrite_config.dart';
import '../core/errors/app_exception.dart';
import 'appwrite_client.dart';

/// Storage service for uploading/deleting GATE PDFs and diagrams in Appwrite
/// Storage buckets (PRD Section 4.3, 6.2, 7.10).
class StorageService {
  StorageService(this._services);

  final AppwriteServices _services;

  Storage get _storage => _services.storage;

  Future<String> uploadPdf({
    required String ownerId,
    required String filename,
    Uint8List? bytes,
    String? filePath,
    void Function(double progress)? onProgress,
  }) async {
    if (!AppwriteConfig.isConfigured) {
      throw const AppException(
        'Appwrite is not configured yet. Provide APPWRITE_ENDPOINT and APPWRITE_PROJECT_ID.',
      );
    }
    if (!filename.toLowerCase().endsWith('.pdf')) {
      throw const AppException('Only .pdf files are supported.');
    }

    final InputFile inputFile;
    if (bytes != null) {
      inputFile = InputFile.fromBytes(
        bytes: bytes,
        filename: filename,
        contentType: 'application/pdf',
      );
    } else if (filePath != null && filePath.isNotEmpty) {
      inputFile = InputFile.fromPath(
        path: filePath,
        filename: filename,
        contentType: 'application/pdf',
      );
    } else {
      throw const AppException('No readable PDF file bytes or path selected.');
    }

    try {
      final uploaded = await _storage.createFile(
        bucketId: AppwriteConfig.paperPdfsBucketId,
        fileId: ID.unique(),
        file: inputFile,
        permissions: [
          Permission.read(Role.user(ownerId)),
          Permission.update(Role.user(ownerId)),
          Permission.delete(Role.user(ownerId)),
        ],
        onProgress: onProgress == null
            ? null
            : (uploadProgress) => onProgress(uploadProgress.progress / 100.0),
      );
      return uploaded.$id;
    } on AppwriteException catch (e) {
      throw AppException(
        e.message ?? 'Failed to upload PDF to Appwrite Storage.',
        code: e.code,
        cause: e,
      );
    }
  }

  Future<void> deletePdfIfPresent(String? fileId) async {
    if (!AppwriteConfig.isConfigured || fileId == null || fileId.isEmpty) {
      return;
    }
    try {
      await _storage.deleteFile(
        bucketId: AppwriteConfig.paperPdfsBucketId,
        fileId: fileId,
      );
    } on AppwriteException catch (e) {
      if (e.code != 404) {
        throw AppException(
          e.message ?? 'Failed to remove PDF from storage.',
          code: e.code,
          cause: e,
        );
      }
    }
  }
}

final storageServiceProvider = Provider<StorageService>((ref) {
  return StorageService(ref.watch(appwriteServicesProvider));
});
