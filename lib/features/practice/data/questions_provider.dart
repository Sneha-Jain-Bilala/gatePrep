import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../appwrite/database_service.dart';
import '../../../appwrite/functions_service.dart';
import '../../../core/config/appwrite_config.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/network/backend_api_service.dart';
import '../../../shared/models/attempt_record.dart';
import '../../../shared/models/question.dart';
import '../../auth/data/auth_provider.dart';

class QuestionsNotifier extends Notifier<List<Question>> {
  @override
  List<Question> build() {
    final userId = ref.watch(authProvider.select((s) => s.user?.userId));
    if (userId == null || userId.isEmpty) {
      return const [];
    }
    Future.microtask(() => _load(userId));
    return const [];
  }

  DatabaseService get _db => ref.read(databaseServiceProvider);
  FunctionsService get _functions => ref.read(functionsServiceProvider);
  BackendApiService get _backend => ref.read(backendApiServiceProvider);

  Future<void> refresh() async {
    final userId = ref.read(authProvider).user?.userId;
    if (userId == null || userId.isEmpty) return;
    await _load(userId);
  }

  Future<void> _load(String userId) async {
    try {
      final items = await _db.listQuestions(userId);
      if (ref.read(authProvider).user?.userId != userId) return;
      state = items;
    } catch (_) {
      // Preserve empty state when backend/database has no records or is unreachable.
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
    await _db.updateQuestionReview(
      questionId: questionId,
      subjectId: subjectId,
      topic: topic,
      subtopic: subtopic,
      marks: marks,
      questionType: questionType,
      correctOptionIds: correctOptionIds,
      natAnswer: natAnswer,
      verificationStatus: verificationStatus,
    );

    state = [
      for (final q in state)
        if (q.id == questionId)
          q.copyWith(
            subjectId: subjectId,
            topic: topic,
            subtopic: subtopic,
            marks: marks,
            questionType: questionType,
            correctOptionIds: correctOptionIds,
            natAnswer: natAnswer,
            verificationStatus: verificationStatus ?? q.verificationStatus,
            needsClassificationReview: false,
          )
        else
          q,
    ];
  }

  /// Checks Appwrite `question_explanations` for a saved explanation first.
  /// If none is saved, fetches a transient explanation from the `groq-explain`
  /// Appwrite Function (`isSaved: false`) without persisting it—so if the user
  /// does not save it from the UI, subsequent visits fetch again.
  Future<QuestionExplanation> fetchGroqExplanation(
    String questionId, {
    bool forceRegenerate = false,
  }) async {
    final userId = ref.read(authProvider).user?.userId;
    if (userId == null || userId.isEmpty) {
      throw const AppException('Sign in to fetch Groq explanations.');
    }

    final question = state.firstWhere(
      (q) => q.id == questionId,
      orElse: () => throw const AppException('Question not found.'),
    );

    if (!forceRegenerate) {
      if (question.explanation != null && question.explanation!.isSaved) {
        return question.explanation!;
      }
      final cached = await _db.getQuestionExplanation(
        ownerId: userId,
        questionId: questionId,
      );
      if (cached != null) {
        state = [
          for (final q in state)
            if (q.id == questionId) q.copyWith(explanation: cached) else q,
        ];
        return cached;
      }
    }

    if (AppwriteConfig.hasBackendApi) {
      final fromBackend = await _backend.requestExplanation(questionId);
      if (fromBackend != null) {
        return fromBackend.copyWith(isSaved: false);
      }
    }

    return _functions.generateExplanation(question);
  }

  /// Explicitly saves a fetched Groq explanation to Appwrite `question_explanations`
  /// so future attempts load it without calling Groq again.
  Future<QuestionExplanation> saveGroqExplanation({
    required String questionId,
    required QuestionExplanation explanation,
  }) async {
    final userId = ref.read(authProvider).user?.userId;
    if (userId == null || userId.isEmpty) {
      throw const AppException('Sign in to save explanations.');
    }

    final saved = await _db.saveQuestionExplanation(
      ownerId: userId,
      questionId: questionId,
      explanation: explanation,
    );

    state = [
      for (final q in state)
        if (q.id == questionId) q.copyWith(explanation: saved) else q,
    ];
    return saved;
  }
}

final questionsProvider = NotifierProvider<QuestionsNotifier, List<Question>>(
  QuestionsNotifier.new,
);

class BookmarksNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() {
    final userId = ref.watch(authProvider.select((s) => s.user?.userId));
    if (userId == null || userId.isEmpty) return <String>{};
    Future.microtask(() => _load(userId));
    return <String>{};
  }

  DatabaseService get _db => ref.read(databaseServiceProvider);

  Future<void> _load(String userId) async {
    try {
      final ids = await _db.listBookmarkIds(userId, kind: 'bookmark');
      if (ref.read(authProvider).user?.userId != userId) return;
      state = ids;
    } catch (_) {}
  }

  Future<void> toggle(String questionId) async {
    final userId = ref.read(authProvider).user?.userId;
    final nextActive = !state.contains(questionId);
    state = nextActive
        ? {...state, questionId}
        : ({...state}..remove(questionId));

    if (userId == null || userId.isEmpty) return;
    try {
      await _db.setBookmarkState(
        ownerId: userId,
        questionId: questionId,
        active: nextActive,
        kind: 'bookmark',
      );
    } catch (_) {
      // Revert optimistic update on failure.
      state = nextActive
          ? ({...state}..remove(questionId))
          : {...state, questionId};
    }
  }
}

final bookmarksProvider = NotifierProvider<BookmarksNotifier, Set<String>>(
  BookmarksNotifier.new,
);

class MarkedForReviewNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() {
    final userId = ref.watch(authProvider.select((s) => s.user?.userId));
    if (userId == null || userId.isEmpty) return <String>{};
    Future.microtask(() => _load(userId));
    return <String>{};
  }

  DatabaseService get _db => ref.read(databaseServiceProvider);

  Future<void> _load(String userId) async {
    try {
      final ids = await _db.listBookmarkIds(userId, kind: 'review');
      if (ref.read(authProvider).user?.userId != userId) return;
      state = ids;
    } catch (_) {}
  }

  Future<void> toggle(String questionId) async {
    final userId = ref.read(authProvider).user?.userId;
    final nextActive = !state.contains(questionId);
    state = nextActive
        ? {...state, questionId}
        : ({...state}..remove(questionId));

    if (userId == null || userId.isEmpty) return;
    try {
      await _db.setBookmarkState(
        ownerId: userId,
        questionId: questionId,
        active: nextActive,
        kind: 'review',
      );
    } catch (_) {
      state = nextActive
          ? ({...state}..remove(questionId))
          : {...state, questionId};
    }
  }
}

final markedForReviewProvider =
    NotifierProvider<MarkedForReviewNotifier, Set<String>>(
  MarkedForReviewNotifier.new,
);

class AttemptsNotifier extends Notifier<List<AttemptRecord>> {
  @override
  List<AttemptRecord> build() {
    final userId = ref.watch(authProvider.select((s) => s.user?.userId));
    if (userId == null || userId.isEmpty) return const [];
    Future.microtask(() => _load(userId));
    return const [];
  }

  DatabaseService get _db => ref.read(databaseServiceProvider);

  Future<void> _load(String userId) async {
    try {
      final list = await _db.listAttempts(userId);
      if (ref.read(authProvider).user?.userId != userId) return;
      state = list;
    } catch (_) {}
  }

  Future<void> recordAttempt({
    required String questionId,
    required String selectedAnswerDisplay,
    required bool? isCorrect,
    int? timeTakenSeconds,
  }) async {
    final userId = ref.read(authProvider).user?.userId;
    if (userId == null || userId.isEmpty) return;

    final draft = AttemptRecord(
      id: '',
      ownerId: userId,
      questionId: questionId,
      selectedAnswerDisplay: selectedAnswerDisplay,
      isCorrect: isCorrect,
      attemptedAt: DateTime.now().toUtc(),
      timeTakenSeconds: timeTakenSeconds,
    );

    final saved = await _db.createAttempt(draft);
    state = [saved, ...state];
  }
}

final attemptsProvider = NotifierProvider<AttemptsNotifier, List<AttemptRecord>>(
  AttemptsNotifier.new,
);
