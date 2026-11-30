import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/models/uploaded_paper.dart';

class PapersNotifier extends Notifier<List<UploadedPaper>> {
  @override
  List<UploadedPaper> build() {
    final now = DateTime.now();
    return [
      UploadedPaper(
        id: 'paper_2024_s1',
        ownerId: 'usr_rohan_cse_01',
        examName: 'GATE CSE',
        branch: 'GATE CSE',
        year: 2024,
        session: 'Set 1',
        questionPdfName: 'GATE_CSE_2024_Set1.pdf',
        questionPdfSizeMb: 3.8,
        answerKeyPdfName: 'GATE_CSE_2024_Set1_OfficialKey.pdf',
        status: PaperProcessingStatus.completed,
        progress: 100,
        statusMessage: 'All 65 questions extracted & matched with official key',
        totalQuestions: 6,
        uncertainCount: 0,
        uploadedAt: now.subtract(const Duration(days: 2)),
      ),
      UploadedPaper(
        id: 'paper_2023',
        ownerId: 'usr_rohan_cse_01',
        examName: 'GATE CSE',
        branch: 'GATE CSE',
        year: 2023,
        session: 'Single Session',
        questionPdfName: 'GATE_CSE_2023_Paper.pdf',
        questionPdfSizeMb: 4.1,
        answerKeyPdfName: 'GATE_CSE_2023_AnswerKey.pdf',
        status: PaperProcessingStatus.needsReview,
        progress: 100,
        statusMessage: '2 questions flagged for classification or answer review',
        totalQuestions: 4,
        uncertainCount: 2,
        uploadedAt: now.subtract(const Duration(days: 5)),
      ),
      UploadedPaper(
        id: 'paper_2022_s2',
        ownerId: 'usr_rohan_cse_01',
        examName: 'GATE CSE',
        branch: 'GATE CSE',
        year: 2022,
        session: 'Set 2',
        questionPdfName: 'GATE_CSE_2022_Set2.pdf',
        questionPdfSizeMb: 3.4,
        answerKeyPdfName: null,
        status: PaperProcessingStatus.classifying,
        progress: 65,
        statusMessage: 'Classifying extracted questions via Groq backend worker',
        totalQuestions: 2,
        uncertainCount: 1,
        uploadedAt: now.subtract(const Duration(minutes: 18)),
      ),
      UploadedPaper(
        id: 'paper_2021',
        ownerId: 'usr_rohan_cse_01',
        examName: 'GATE CSE',
        branch: 'GATE CSE',
        year: 2021,
        session: 'Set 1',
        questionPdfName: 'GATE_CSE_2021_Scanned.pdf',
        questionPdfSizeMb: 7.9,
        answerKeyPdfName: null,
        status: PaperProcessingStatus.failed,
        progress: 28,
        statusMessage: 'OCR fallback stopped on page 12',
        errorMessage:
            'Low-resolution scanned pages detected (OCR confidence < 40%). Re-upload a clearer PDF or retry processing.',
        totalQuestions: 0,
        uncertainCount: 0,
        uploadedAt: now.subtract(const Duration(days: 8)),
      ),
    ];
  }

  /// Simulates uploading a PDF to Appwrite Storage and starting a FastAPI job.
  void uploadPaper({
    required String examName,
    required String branch,
    required int year,
    required String session,
    required String questionPdfName,
    required double questionPdfSizeMb,
    String? answerKeyPdfName,
  }) {
    final newId = 'paper_${DateTime.now().millisecondsSinceEpoch}';
    final initial = UploadedPaper(
      id: newId,
      ownerId: 'usr_rohan_cse_01',
      examName: examName,
      branch: branch,
      year: year,
      session: session,
      questionPdfName: questionPdfName,
      questionPdfSizeMb: questionPdfSizeMb,
      answerKeyPdfName: answerKeyPdfName,
      status: PaperProcessingStatus.uploaded,
      progress: 15,
      statusMessage: 'Uploaded to Appwrite Storage · Enqueuing FastAPI job',
      totalQuestions: 0,
      uploadedAt: DateTime.now(),
    );

    state = [initial, ...state];
    _simulatePipelineProgress(newId, hasAnswerKey: answerKeyPdfName != null);
  }

  void retryJob(String paperId) {
    final index = state.indexWhere((p) => p.id == paperId);
    if (index == -1) return;

    final current = state[index];
    final updated = current.copyWith(
      status: PaperProcessingStatus.queued,
      progress: 10,
      statusMessage: 'Retry requested · Queued in FastAPI background worker',
      errorMessage: null,
    );
    state = [
      for (final p in state)
        if (p.id == paperId) updated else p,
    ];
    _simulatePipelineProgress(
      paperId,
      hasAnswerKey: current.answerKeyPdfName != null,
    );
  }

  void markPaperReviewed(String paperId) {
    state = [
      for (final p in state)
        if (p.id == paperId)
          p.copyWith(
            status: PaperProcessingStatus.completed,
            uncertainCount: 0,
            statusMessage: 'Manually verified and marked complete',
          )
        else
          p,
    ];
  }

  void deletePaper(String paperId) {
    state = state.where((p) => p.id != paperId).toList();
  }

  void _simulatePipelineProgress(
    String paperId, {
    required bool hasAnswerKey,
  }) {
    final stages = <(PaperProcessingStatus, int, String)>[
      (
        PaperProcessingStatus.extracting,
        35,
        'PyMuPDF extracting question stems, options, and page numbers',
      ),
      (
        PaperProcessingStatus.classifying,
        65,
        'Classifying subject, topic, and subtopic using controlled taxonomy',
      ),
      if (hasAnswerKey)
        (
          PaperProcessingStatus.matchingAnswers,
          88,
          'Matching extracted questions against official answer-key PDF',
        ),
      (
        hasAnswerKey
            ? PaperProcessingStatus.completed
            : PaperProcessingStatus.needsReview,
        100,
        hasAnswerKey
            ? 'Extraction & answer-key matching complete'
            : 'Questions extracted · No answer key supplied (needs review)',
      ),
    ];

    for (var i = 0; i < stages.length; i++) {
      Timer(Duration(milliseconds: 900 * (i + 1)), () {
        if (!state.any((p) => p.id == paperId)) return;
        final stage = stages[i];
        state = [
          for (final p in state)
            if (p.id == paperId)
              p.copyWith(
                status: stage.$1,
                progress: stage.$2,
                statusMessage: stage.$3,
                totalQuestions: stage.$2 == 100 ? 12 : p.totalQuestions,
                uncertainCount:
                    stage.$1 == PaperProcessingStatus.needsReview ? 2 : 0,
              )
            else
              p,
        ];
      });
    }
  }
}

final papersProvider = NotifierProvider<PapersNotifier, List<UploadedPaper>>(
  PapersNotifier.new,
);
