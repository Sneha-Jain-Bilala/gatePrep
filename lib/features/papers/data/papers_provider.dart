import 'dart:async';
import 'dart:typed_data';

import 'package:appwrite/appwrite.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../appwrite/database_service.dart';
import '../../../appwrite/functions_service.dart';
import '../../../appwrite/storage_service.dart';
import '../../../core/config/appwrite_config.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/network/backend_api_service.dart';
import '../../../shared/models/uploaded_paper.dart';
import '../../auth/data/auth_provider.dart';

class PapersNotifier extends Notifier<List<UploadedPaper>> {
  RealtimeSubscription? _subscription;

  @override
  List<UploadedPaper> build() {
    final userId = ref.watch(authProvider.select((s) => s.user?.userId));
    _subscription?.close();
    _subscription = null;

    ref.onDispose(() {
      _subscription?.close();
      _subscription = null;
    });

    if (userId == null || userId.isEmpty) {
      return const [];
    }

    Future.microtask(() => _loadAndSubscribe(userId));
    return const [];
  }

  DatabaseService get _db => ref.read(databaseServiceProvider);
  StorageService get _storage => ref.read(storageServiceProvider);
  FunctionsService get _functions => ref.read(functionsServiceProvider);
  BackendApiService get _backend => ref.read(backendApiServiceProvider);

  Future<void> refresh() async {
    final userId = ref.read(authProvider).user?.userId;
    if (userId == null || userId.isEmpty) return;
    final papers = await _db.listPapers(userId);
    state = papers;
  }

  Future<void> _loadAndSubscribe(String userId) async {
    try {
      final papers = await _db.listPapers(userId);
      if (ref.read(authProvider).user?.userId != userId) return;
      state = papers;

      _subscription = _db.subscribePapers((event) {
        final payload = event.payload;
        if (payload['ownerId']?.toString() != userId) return;
        refresh();
      });
    } catch (_) {
      // Keep empty list if Appwrite is unreachable or unconfigured.
    }
  }

  /// Uploads PDFs to Appwrite Storage, saves `uploaded_papers` and
  /// `processing_jobs` records in Appwrite Databases, and optionally enqueues
  /// processing on the FastAPI backend (PRD Section 4.3, 6.4, 8.1).
  Future<void> uploadPaper({
    required String examName,
    required String branch,
    required int year,
    required String session,
    required String questionPdfName,
    required double questionPdfSizeMb,
    Uint8List? questionPdfBytes,
    String? questionPdfPath,
    String? answerKeyPdfName,
    Uint8List? answerKeyPdfBytes,
    String? answerKeyPdfPath,
    void Function(double progress)? onProgress,
  }) async {
    final user = ref.read(authProvider).user;
    if (user == null) {
      throw const AppException('You must be signed in to upload papers.');
    }

    final questionFileId = await _storage.uploadPdf(
      ownerId: user.userId,
      filename: questionPdfName,
      bytes: questionPdfBytes,
      filePath: questionPdfPath,
      onProgress: onProgress,
    );

    String? answerKeyFileId;
    if (answerKeyPdfName != null &&
        (answerKeyPdfBytes != null || answerKeyPdfPath != null)) {
      answerKeyFileId = await _storage.uploadPdf(
        ownerId: user.userId,
        filename: answerKeyPdfName,
        bytes: answerKeyPdfBytes,
        filePath: answerKeyPdfPath,
      );
    }

    final now = DateTime.now().toUtc();
    final paperId = ID.unique();
    final initial = UploadedPaper(
      id: paperId,
      ownerId: user.userId,
      examName: examName,
      branch: branch,
      year: year,
      session: session,
      questionPdfFileId: questionFileId,
      questionPdfName: questionPdfName,
      questionPdfSizeMb: questionPdfSizeMb,
      answerKeyPdfFileId: answerKeyFileId,
      answerKeyPdfName: answerKeyPdfName,
      status: PaperProcessingStatus.uploaded,
      progress: 15,
      statusMessage: 'Uploaded to Appwrite Storage · Enqueuing Appwrite Function',
      totalQuestions: 0,
      uploadedAt: now,
      updatedAt: now,
    );

    final createdPaper = await _db.createPaper(initial);
    state = [createdPaper, ...state];

    final jobId = await _db.createProcessingJob(
      ownerId: user.userId,
      paperId: createdPaper.id,
    );

    try {
      String? remoteJobId;
      if (AppwriteConfig.hasBackendApi) {
        remoteJobId = await _backend.enqueuePaperProcessing(
          paperId: createdPaper.id,
          questionPdfFileId: questionFileId,
          answerKeyPdfFileId: answerKeyFileId,
        );
      } else {
        remoteJobId = await _functions.enqueuePaperProcessing(createdPaper.id);
      }
      final updated = await _db.updatePaper(createdPaper.id, {
        'processingStatus': PaperProcessingStatus.queued.apiValue,
        'processingJobId': remoteJobId ?? jobId,
        'progress': 20,
        'statusMessage': 'Queued for PDF extraction & Groq classification',
      });
      _replacePaper(updated);
    } catch (e) {
      final failed = await _db.updatePaper(createdPaper.id, {
        'processingStatus': PaperProcessingStatus.failed.apiValue,
        'processingJobId': jobId,
        'errorMessage': e.toString(),
        'statusMessage': 'Failed to enqueue processing job',
      });
      _replacePaper(failed);
    }
  }

  Future<void> retryJob(String paperId) async {
    final index = state.indexWhere((p) => p.id == paperId);
    if (index == -1) return;
    final current = state[index];

    final updated = await _db.updatePaper(paperId, {
      'processingStatus': PaperProcessingStatus.queued.apiValue,
      'progress': 10,
      'statusMessage': 'Retry requested · Queued for Appwrite Function processing',
      'errorMessage': null,
    });
    _replacePaper(updated);

    if (AppwriteConfig.hasBackendApi) {
      if (current.processingJobId != null &&
          current.processingJobId!.isNotEmpty) {
        await _backend.retryJob(current.processingJobId!);
      } else {
        await _backend.enqueuePaperProcessing(
          paperId: current.id,
          questionPdfFileId: current.questionPdfFileId,
          answerKeyPdfFileId: current.answerKeyPdfFileId,
        );
      }
    } else {
      await _functions.enqueuePaperProcessing(current.id);
    }
  }

  Future<void> markPaperReviewed(String paperId) async {
    final updated = await _db.updatePaper(paperId, {
      'processingStatus': PaperProcessingStatus.completed.apiValue,
      'uncertainCount': 0,
      'progress': 100,
      'statusMessage': 'Manually verified and marked complete',
    });
    _replacePaper(updated);
  }

  Future<void> deletePaper(String paperId) async {
    final user = ref.read(authProvider).user;
    if (user == null) return;
    final index = state.indexWhere((p) => p.id == paperId);
    if (index == -1) return;
    final paper = state[index];

    await _storage.deletePdfIfPresent(paper.questionPdfFileId);
    await _storage.deletePdfIfPresent(paper.answerKeyPdfFileId);
    await _db.deletePaperAndDerivedRecords(
      ownerId: user.userId,
      paperId: paperId,
    );
    state = state.where((p) => p.id != paperId).toList();
  }

  void _replacePaper(UploadedPaper updated) {
    state = [
      for (final p in state)
        if (p.id == updated.id) updated else p,
    ];
  }
}

final papersProvider = NotifierProvider<PapersNotifier, List<UploadedPaper>>(
  PapersNotifier.new,
);
