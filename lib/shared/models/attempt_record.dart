/// Student attempt record matching PRD Section 7.7.
class AttemptRecord {
  const AttemptRecord({
    required this.id,
    required this.questionId,
    required this.selectedAnswerDisplay,
    required this.isCorrect,
    required this.attemptedAt,
    this.timeTakenSeconds,
  });

  final String id;
  final String questionId;
  final String selectedAnswerDisplay;
  final bool? isCorrect; // null if question answer was unverified/unmatched
  final DateTime attemptedAt;
  final int? timeTakenSeconds;
}
