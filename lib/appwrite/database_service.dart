import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart' as models;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/config/appwrite_config.dart';
import '../core/errors/app_exception.dart';
import '../shared/models/attempt_record.dart';
import '../shared/models/question.dart';
import '../shared/models/uploaded_paper.dart';
import 'appwrite_client.dart';

/// Database service for all Appwrite TablesDB tables defined in PRD Section 7.
class DatabaseService {
  DatabaseService(this._services);

  final AppwriteServices _services;

  TablesDB get _tablesDB => _services.tablesDB;
  Realtime get _realtime => _services.realtime;

  List<String> _ownerPermissions(String userId) => [
        Permission.read(Role.user(userId)),
        Permission.update(Role.user(userId)),
        Permission.delete(Role.user(userId)),
      ];

  Future<List<models.Row>> _listAllRows({
    required String tableId,
    List<String> queries = const [],
  }) async {
    const pageSize = 100;
    final all = <models.Row>[];
    String? cursor;

    while (true) {
      final pageQueries = <String>[
        ...queries,
        Query.limit(pageSize),
        if (cursor != null) Query.cursorAfter(cursor),
      ];
      final res = await _tablesDB.listRows(
        databaseId: AppwriteConfig.databaseId,
        tableId: tableId,
        queries: pageQueries,
      );
      all.addAll(res.rows);
      if (res.rows.length < pageSize) break;
      cursor = res.rows.last.$id;
    }
    return all;
  }

  // ---------------------------------------------------------------------------
  // Uploaded Papers & Processing Jobs (PRD 7.2 & 7.9)
  // ---------------------------------------------------------------------------

  Future<List<UploadedPaper>> listPapers(String ownerId) async {
    if (!AppwriteConfig.isConfigured) return const [];
    try {
      final rows = await _listAllRows(
        tableId: AppwriteConfig.uploadedPapersCollectionId,
        queries: [
          Query.equal('ownerId', ownerId),
          Query.orderDesc('createdAt'),
        ],
      );
      return rows
          .map((r) => UploadedPaper.fromMap(r.data, id: r.$id))
          .toList();
    } on AppwriteException catch (e) {
      throw AppException(
        e.message ?? 'Failed to load uploaded papers.',
        code: e.code,
        cause: e,
      );
    }
  }

  Future<UploadedPaper> createPaper(UploadedPaper paper) async {
    try {
      final row = await _tablesDB.createRow(
        databaseId: AppwriteConfig.databaseId,
        tableId: AppwriteConfig.uploadedPapersCollectionId,
        rowId: paper.id.isEmpty ? ID.unique() : paper.id,
        data: paper.toMap(),
        permissions: _ownerPermissions(paper.ownerId),
      );
      return UploadedPaper.fromMap(row.data, id: row.$id);
    } on AppwriteException catch (e) {
      throw AppException(
        e.message ?? 'Failed to save paper metadata.',
        code: e.code,
        cause: e,
      );
    }
  }

  Future<UploadedPaper> updatePaper(
    String paperId,
    Map<String, dynamic> fields,
  ) async {
    try {
      final row = await _tablesDB.updateRow(
        databaseId: AppwriteConfig.databaseId,
        tableId: AppwriteConfig.uploadedPapersCollectionId,
        rowId: paperId,
        data: {
          ...fields,
          'updatedAt': DateTime.now().toUtc().toIso8601String(),
        },
      );
      return UploadedPaper.fromMap(row.data, id: row.$id);
    } on AppwriteException catch (e) {
      throw AppException(
        e.message ?? 'Failed to update paper.',
        code: e.code,
        cause: e,
      );
    }
  }

  Future<void> deletePaperAndDerivedRecords({
    required String ownerId,
    required String paperId,
  }) async {
    try {
      final questionRows = await _listAllRows(
        tableId: AppwriteConfig.questionsCollectionId,
        queries: [
          Query.equal('ownerId', ownerId),
          Query.equal('paperId', paperId),
        ],
      );
      for (final qRow in questionRows) {
        final expRows = await _listAllRows(
          tableId: AppwriteConfig.questionExplanationsCollectionId,
          queries: [
            Query.equal('ownerId', ownerId),
            Query.equal('questionId', qRow.$id),
          ],
        );
        for (final exp in expRows) {
          await _tablesDB.deleteRow(
            databaseId: AppwriteConfig.databaseId,
            tableId: AppwriteConfig.questionExplanationsCollectionId,
            rowId: exp.$id,
          );
        }
        await _tablesDB.deleteRow(
          databaseId: AppwriteConfig.databaseId,
          tableId: AppwriteConfig.questionsCollectionId,
          rowId: qRow.$id,
        );
      }

      final jobRows = await _listAllRows(
        tableId: AppwriteConfig.processingJobsCollectionId,
        queries: [
          Query.equal('ownerId', ownerId),
          Query.equal('paperId', paperId),
        ],
      );
      for (final jobRow in jobRows) {
        await _tablesDB.deleteRow(
          databaseId: AppwriteConfig.databaseId,
          tableId: AppwriteConfig.processingJobsCollectionId,
          rowId: jobRow.$id,
        );
      }

      await _tablesDB.deleteRow(
        databaseId: AppwriteConfig.databaseId,
        tableId: AppwriteConfig.uploadedPapersCollectionId,
        rowId: paperId,
      );
    } on AppwriteException catch (e) {
      throw AppException(
        e.message ?? 'Failed to delete paper.',
        code: e.code,
        cause: e,
      );
    }
  }

  Future<String> createProcessingJob({
    required String ownerId,
    required String paperId,
    String jobType = 'extract_and_classify',
  }) async {
    final now = DateTime.now().toUtc().toIso8601String();
    final row = await _tablesDB.createRow(
      databaseId: AppwriteConfig.databaseId,
      tableId: AppwriteConfig.processingJobsCollectionId,
      rowId: ID.unique(),
      data: {
        'ownerId': ownerId,
        'paperId': paperId,
        'jobType': jobType,
        'status': PaperProcessingStatus.queued.apiValue,
        'progress': 5,
        'attemptCount': 1,
        'createdAt': now,
      },
      permissions: _ownerPermissions(ownerId),
    );
    return row.$id;
  }

  RealtimeSubscription? subscribePapers(
    void Function(RealtimeMessage message) onEvent,
  ) {
    if (!AppwriteConfig.isConfigured) return null;
    final sub = _realtime.subscribe([
      Channel.tablesdb(AppwriteConfig.databaseId)
          .table(AppwriteConfig.uploadedPapersCollectionId)
          .row(),
      Channel.tablesdb(AppwriteConfig.databaseId)
          .table(AppwriteConfig.processingJobsCollectionId)
          .row(),
    ]);
    sub.stream.listen(onEvent, onError: (_) {});
    return sub;
  }

  // ---------------------------------------------------------------------------
  // Questions & Explanations (PRD 7.5 & 7.6)
  // ---------------------------------------------------------------------------

  Future<List<Question>> listQuestions(String ownerId) async {
    if (!AppwriteConfig.isConfigured) return const [];
    try {
      final questionRows = await _listAllRows(
        tableId: AppwriteConfig.questionsCollectionId,
        queries: [
          Query.equal('ownerId', ownerId),
          Query.orderDesc('year'),
        ],
      );
      if (questionRows.isEmpty) return const [];

      final explanationRows = await _listAllRows(
        tableId: AppwriteConfig.questionExplanationsCollectionId,
        queries: [Query.equal('ownerId', ownerId)],
      );
      final explanationsByQuestion = <String, QuestionExplanation>{};
      for (final row in explanationRows) {
        final qId = (row.data['questionId'] ?? '').toString();
        if (qId.isNotEmpty) {
          explanationsByQuestion[qId] = QuestionExplanation.fromMap(row.data);
        }
      }

      return questionRows
          .map(
            (row) => Question.fromMap(
              row.data,
              id: row.$id,
              explanation: explanationsByQuestion[row.$id],
            ),
          )
          .toList();
    } on AppwriteException catch (e) {
      throw AppException(
        e.message ?? 'Failed to load questions.',
        code: e.code,
        cause: e,
      );
    }
  }

  Future<void> updateQuestionReview({
    required String questionId,
    required String subjectId,
    required String topic,
    required String subtopic,
    required int marks,
    required QuestionType questionType,
    List<String>? correctOptionIds,
    double? natAnswer,
    VerificationStatus? verificationStatus,
  }) async {
    try {
      final data = <String, dynamic>{
        'subjectId': subjectId,
        'topicId': topic,
        'subtopicId': subtopic,
        'marks': marks,
        'questionType': questionType.apiValue,
        'needsClassificationReview': false,
        'updatedAt': DateTime.now().toUtc().toIso8601String(),
        if (verificationStatus != null)
          'verificationStatus': verificationStatus.apiValue,
      };
      await _tablesDB.updateRow(
        databaseId: AppwriteConfig.databaseId,
        tableId: AppwriteConfig.questionsCollectionId,
        rowId: questionId,
        data: data,
      );
    } on AppwriteException catch (e) {
      throw AppException(
        e.message ?? 'Failed to save classification corrections.',
        code: e.code,
        cause: e,
      );
    }
  }

  Future<QuestionExplanation?> getQuestionExplanation({
    required String ownerId,
    required String questionId,
  }) async {
    if (!AppwriteConfig.isConfigured) return null;
    final res = await _tablesDB.listRows(
      databaseId: AppwriteConfig.databaseId,
      tableId: AppwriteConfig.questionExplanationsCollectionId,
      queries: [
        Query.equal('ownerId', ownerId),
        Query.equal('questionId', questionId),
        Query.limit(1),
      ],
    );
    if (res.rows.isEmpty) return null;
    return QuestionExplanation.fromMap(res.rows.first.data, isSaved: true);
  }

  Future<QuestionExplanation> saveQuestionExplanation({
    required String ownerId,
    required String questionId,
    required QuestionExplanation explanation,
  }) async {
    try {
      final rowId = questionId.length <= 36
          ? questionId
          : questionId.substring(0, 36);
      await _tablesDB.upsertRow(
        databaseId: AppwriteConfig.databaseId,
        tableId: AppwriteConfig.questionExplanationsCollectionId,
        rowId: rowId,
        data: explanation.toMap(ownerId: ownerId, questionId: questionId),
        permissions: _ownerPermissions(ownerId),
      );
      return explanation.copyWith(isSaved: true);
    } on AppwriteException catch (e) {
      throw AppException(
        e.message ?? 'Failed to save explanation to Appwrite.',
        code: e.code,
        cause: e,
      );
    }
  }

  // ---------------------------------------------------------------------------
  // User Attempts (PRD 7.7)
  // ---------------------------------------------------------------------------

  Future<List<AttemptRecord>> listAttempts(String ownerId) async {
    if (!AppwriteConfig.isConfigured) return const [];
    try {
      final rows = await _listAllRows(
        tableId: AppwriteConfig.userAttemptsCollectionId,
        queries: [
          Query.equal('ownerId', ownerId),
          Query.orderDesc('attemptedAt'),
        ],
      );
      return rows
          .map((r) => AttemptRecord.fromMap(r.data, id: r.$id))
          .toList();
    } on AppwriteException catch (e) {
      throw AppException(
        e.message ?? 'Failed to load attempts.',
        code: e.code,
        cause: e,
      );
    }
  }

  Future<AttemptRecord> createAttempt(AttemptRecord attempt) async {
    try {
      final row = await _tablesDB.createRow(
        databaseId: AppwriteConfig.databaseId,
        tableId: AppwriteConfig.userAttemptsCollectionId,
        rowId: ID.unique(),
        data: attempt.toMap(),
        permissions: _ownerPermissions(attempt.ownerId),
      );
      return AttemptRecord.fromMap(row.data, id: row.$id);
    } on AppwriteException catch (e) {
      throw AppException(
        e.message ?? 'Failed to save attempt.',
        code: e.code,
        cause: e,
      );
    }
  }

  // ---------------------------------------------------------------------------
  // Bookmarks & Marked-for-Review (PRD 7.8 & 4.12)
  // ---------------------------------------------------------------------------

  Future<Set<String>> listBookmarkIds(
    String ownerId, {
    String kind = 'bookmark',
  }) async {
    if (!AppwriteConfig.isConfigured) return <String>{};
    try {
      final rows = await _listAllRows(
        tableId: AppwriteConfig.bookmarksCollectionId,
        queries: [
          Query.equal('ownerId', ownerId),
          Query.equal('kind', kind),
        ],
      );
      return rows
          .map((r) => (r.data['questionId'] ?? '').toString())
          .where((id) => id.isNotEmpty)
          .toSet();
    } on AppwriteException catch (e) {
      throw AppException(
        e.message ?? 'Failed to load bookmarks.',
        code: e.code,
        cause: e,
      );
    }
  }

  Future<void> setBookmarkState({
    required String ownerId,
    required String questionId,
    required bool active,
    String kind = 'bookmark',
  }) async {
    try {
      final existing = await _tablesDB.listRows(
        databaseId: AppwriteConfig.databaseId,
        tableId: AppwriteConfig.bookmarksCollectionId,
        queries: [
          Query.equal('ownerId', ownerId),
          Query.equal('questionId', questionId),
          Query.equal('kind', kind),
          Query.limit(5),
        ],
      );
      if (active) {
        if (existing.rows.isEmpty) {
          await _tablesDB.createRow(
            databaseId: AppwriteConfig.databaseId,
            tableId: AppwriteConfig.bookmarksCollectionId,
            rowId: ID.unique(),
            data: {
              'ownerId': ownerId,
              'questionId': questionId,
              'kind': kind,
              'createdAt': DateTime.now().toUtc().toIso8601String(),
            },
            permissions: _ownerPermissions(ownerId),
          );
        }
      } else {
        for (final row in existing.rows) {
          await _tablesDB.deleteRow(
            databaseId: AppwriteConfig.databaseId,
            tableId: AppwriteConfig.bookmarksCollectionId,
            rowId: row.$id,
          );
        }
      }
    } on AppwriteException catch (e) {
      throw AppException(
        e.message ?? 'Failed to update bookmark.',
        code: e.code,
        cause: e,
      );
    }
  }
}

final databaseServiceProvider = Provider<DatabaseService>((ref) {
  return DatabaseService(ref.watch(appwriteServicesProvider));
});
