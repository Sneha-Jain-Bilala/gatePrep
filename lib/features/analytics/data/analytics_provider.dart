import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/gate_taxonomy.dart';
import '../../../shared/models/attempt_record.dart';
import '../../../shared/models/question.dart';
import '../../../shared/models/uploaded_paper.dart';
import '../../papers/data/papers_provider.dart';
import '../../practice/data/questions_provider.dart';

class SubjectStat {
  const SubjectStat({
    required this.subject,
    required this.totalQuestions,
    required this.attemptedCount,
    required this.correctCount,
  });

  final GateSubject subject;
  final int totalQuestions;
  final int attemptedCount;
  final int correctCount;

  double get accuracy =>
      attemptedCount == 0 ? 0 : (correctCount / attemptedCount) * 100;
}

class TopicStat {
  const TopicStat({
    required this.subjectId,
    required this.subjectName,
    required this.topic,
    required this.attemptedCount,
    required this.correctCount,
  });

  final String subjectId;
  final String subjectName;
  final String topic;
  final int attemptedCount;
  final int correctCount;

  double get accuracy =>
      attemptedCount == 0 ? 0 : (correctCount / attemptedCount) * 100;
}

class AnalyticsSummary {
  const AnalyticsSummary({
    required this.uploadedPapersCount,
    required this.extractedQuestionsCount,
    required this.attemptedCount,
    required this.correctCount,
    required this.incorrectCount,
    required this.overallAccuracy,
    required this.oneMarkAccuracy,
    required this.twoMarkAccuracy,
    required this.subjectStats,
    required this.weakTopics,
    required this.latestAttemptByQuestion,
  });

  final int uploadedPapersCount;
  final int extractedQuestionsCount;
  final int attemptedCount;
  final int correctCount;
  final int incorrectCount;
  final double overallAccuracy;
  final double oneMarkAccuracy;
  final double twoMarkAccuracy;
  final List<SubjectStat> subjectStats;
  final List<TopicStat> weakTopics;
  final Map<String, AttemptRecord> latestAttemptByQuestion;
}

/// Computes all dashboard & performance metrics directly from saved records
/// (PRD Section 4.2 & 4.13).
final analyticsSummaryProvider = Provider<AnalyticsSummary>((ref) {
  final papers = ref.watch(papersProvider);
  final questions = ref.watch(questionsProvider);
  final attempts = ref.watch(attemptsProvider);

  final questionMap = <String, Question>{for (final q in questions) q.id: q};

  // Latest verified attempt per question
  final latestByQuestion = <String, AttemptRecord>{};
  for (final attempt in attempts) {
    latestByQuestion.putIfAbsent(attempt.questionId, () => attempt);
  }

  var evaluatedAttempts = 0;
  var correctCount = 0;
  var incorrectCount = 0;
  var oneMarkTotal = 0;
  var oneMarkCorrect = 0;
  var twoMarkTotal = 0;
  var twoMarkCorrect = 0;

  for (final attempt in latestByQuestion.values) {
    final q = questionMap[attempt.questionId];
    if (q == null || attempt.isCorrect == null) continue;
    evaluatedAttempts++;
    if (attempt.isCorrect!) {
      correctCount++;
    } else {
      incorrectCount++;
    }
    if (q.marks == 1) {
      oneMarkTotal++;
      if (attempt.isCorrect!) oneMarkCorrect++;
    } else {
      twoMarkTotal++;
      if (attempt.isCorrect!) twoMarkCorrect++;
    }
  }

  final subjectStats = <SubjectStat>[];
  for (final subject in GateTaxonomy.cseSubjects) {
    final subjectQuestions =
        questions.where((q) => q.subjectId == subject.id).toList();
    if (subjectQuestions.isEmpty) continue;
    var sAttempted = 0;
    var sCorrect = 0;
    for (final q in subjectQuestions) {
      final att = latestByQuestion[q.id];
      if (att != null && att.isCorrect != null) {
        sAttempted++;
        if (att.isCorrect!) sCorrect++;
      }
    }
    subjectStats.add(
      SubjectStat(
        subject: subject,
        totalQuestions: subjectQuestions.length,
        attemptedCount: sAttempted,
        correctCount: sCorrect,
      ),
    );
  }

  subjectStats.sort((a, b) {
    if (a.attemptedCount == 0 && b.attemptedCount == 0) {
      return b.totalQuestions.compareTo(a.totalQuestions);
    }
    if (a.attemptedCount == 0) return 1;
    if (b.attemptedCount == 0) return -1;
    return b.accuracy.compareTo(a.accuracy);
  });

  // Topic-wise accuracy from actual recorded attempts
  final topicBuckets = <String, List<AttemptRecord>>{};
  final topicToSubject = <String, String>{};
  for (final attempt in latestByQuestion.values) {
    final q = questionMap[attempt.questionId];
    if (q == null || attempt.isCorrect == null) continue;
    final key = '${q.subjectId}::${q.topic}';
    topicBuckets.putIfAbsent(key, () => []).add(attempt);
    topicToSubject[key] = q.subjectId;
  }

  final weakTopics = <TopicStat>[];
  for (final entry in topicBuckets.entries) {
    final subjectId = topicToSubject[entry.key]!;
    final topicName = entry.key.split('::').last;
    final subjectName = GateTaxonomy.byId(subjectId).name;
    final total = entry.value.length;
    final correct = entry.value.where((a) => a.isCorrect == true).length;
    final stat = TopicStat(
      subjectId: subjectId,
      subjectName: subjectName,
      topic: topicName,
      attemptedCount: total,
      correctCount: correct,
    );
    if (stat.accuracy < 75) {
      weakTopics.add(stat);
    }
  }
  weakTopics.sort((a, b) => a.accuracy.compareTo(b.accuracy));

  return AnalyticsSummary(
    uploadedPapersCount: papers
        .where((p) => p.status != PaperProcessingStatus.failed)
        .length,
    extractedQuestionsCount: questions.length,
    attemptedCount: evaluatedAttempts,
    correctCount: correctCount,
    incorrectCount: incorrectCount,
    overallAccuracy:
        evaluatedAttempts == 0 ? 0 : (correctCount / evaluatedAttempts) * 100,
    oneMarkAccuracy:
        oneMarkTotal == 0 ? 0 : (oneMarkCorrect / oneMarkTotal) * 100,
    twoMarkAccuracy:
        twoMarkTotal == 0 ? 0 : (twoMarkCorrect / twoMarkTotal) * 100,
    subjectStats: subjectStats,
    weakTopics: weakTopics,
    latestAttemptByQuestion: latestByQuestion,
  );
});
