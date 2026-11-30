/// Student attempt record matching PRD Section 7.7.
class AttemptRecord {
  const AttemptRecord({
    required this.id,
    required this.questionId,
    required this.selectedAnswerDisplay,
    required this.isCorrect,
    required this.attemptedAt,
    this.ownerId = '',
    this.timeTakenSeconds,
    this.practiceSessionId,
  });

  final String id;
  final String ownerId;
  final String questionId;
  final String selectedAnswerDisplay;
  final bool? isCorrect; // null if question answer was unverified/unmatched
  final DateTime attemptedAt;
  final int? timeTakenSeconds;
  final String? practiceSessionId;

  factory AttemptRecord.fromMap(Map<String, dynamic> map, {String? id}) {
    return AttemptRecord(
      id: id ?? (map[r'$id'] ?? '').toString(),
      ownerId: (map['ownerId'] ?? '').toString(),
      questionId: (map['questionId'] ?? '').toString(),
      selectedAnswerDisplay: (map['selectedAnswer'] ?? '').toString(),
      isCorrect: map['isCorrect'] as bool?,
      attemptedAt: DateTime.tryParse((map['attemptedAt'] ?? '').toString()) ??
          DateTime.now(),
      timeTakenSeconds: (map['timeTakenSeconds'] as num?)?.toInt(),
      practiceSessionId: map['practiceSessionId']?.toString(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'ownerId': ownerId,
      'questionId': questionId,
      'selectedAnswer': selectedAnswerDisplay,
      if (isCorrect != null) 'isCorrect': isCorrect,
      if (timeTakenSeconds != null) 'timeTakenSeconds': timeTakenSeconds,
      'attemptedAt': attemptedAt.toUtc().toIso8601String(),
      if (practiceSessionId != null) 'practiceSessionId': practiceSessionId,
    };
  }
}
