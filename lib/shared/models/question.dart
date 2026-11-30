/// Question types from PRD Section 4.8.
enum QuestionType { mcq, msq, nat }

extension QuestionTypeX on QuestionType {
  String get label {
    switch (this) {
      case QuestionType.mcq:
        return 'MCQ';
      case QuestionType.msq:
        return 'MSQ';
      case QuestionType.nat:
        return 'NAT';
    }
  }

  String get fullLabel {
    switch (this) {
      case QuestionType.mcq:
        return 'MCQ · Single Choice';
      case QuestionType.msq:
        return 'MSQ · Multiple Select';
      case QuestionType.nat:
        return 'NAT · Numerical';
    }
  }
}

/// Answer verification states from PRD Section 9.
enum VerificationStatus {
  unmatched,
  provisional,
  needsReview,
  verifiedOfficial,
  verifiedManual,
}

extension VerificationStatusX on VerificationStatus {
  String get badgeLabel {
    switch (this) {
      case VerificationStatus.verifiedOfficial:
        return 'Verified: Official Answer Key';
      case VerificationStatus.verifiedManual:
        return 'Verified: Manual Entry';
      case VerificationStatus.provisional:
        return 'Provisional: AI-Suggested (Unverified)';
      case VerificationStatus.needsReview:
        return 'Needs Review: Uncertain Match';
      case VerificationStatus.unmatched:
        return 'Unverified: No Answer Key';
    }
  }

  bool get isVerified =>
      this == VerificationStatus.verifiedOfficial ||
      this == VerificationStatus.verifiedManual;
}

class QuestionOption {
  const QuestionOption({
    required this.id,
    required this.text,
  });

  final String id; // e.g., 'A', 'B', 'C', 'D'
  final String text;
}

/// Groq AI explanation payload matching PRD Section 4.10 & 7.6.
class QuestionExplanation {
  const QuestionExplanation({
    required this.simpleExplanation,
    required this.stepByStepSolution,
    required this.formulasUsed,
    required this.whyOtherOptionsAreWrong,
    required this.memoryTip,
    required this.commonMistake,
    required this.relatedConcepts,
    this.provider = 'Groq',
    this.model = 'llama-3.3-70b-versatile',
    this.isAvailable = true,
  });

  final String simpleExplanation;
  final List<String> stepByStepSolution;
  final List<String> formulasUsed;
  final Map<String, String> whyOtherOptionsAreWrong;
  final String memoryTip;
  final String commonMistake;
  final List<String> relatedConcepts;
  final String provider;
  final String model;
  final bool isAvailable;
}

/// Question entity matching PRD Section 7.5.
class Question {
  const Question({
    required this.id,
    required this.paperId,
    required this.paperTitle,
    required this.branch,
    required this.year,
    required this.questionNumber,
    required this.sourcePage,
    required this.subjectId,
    required this.topic,
    required this.subtopic,
    required this.marks,
    required this.questionType,
    required this.questionText,
    this.codeOrTableSnippet,
    this.options = const [],
    this.correctOptionIds = const [],
    this.natAnswer,
    this.natTolerance = 0.0,
    required this.verificationStatus,
    this.classificationConfidence = 0.95,
    this.needsClassificationReview = false,
    this.explanation,
  });

  final String id;
  final String paperId;
  final String paperTitle;
  final String branch;
  final int year;
  final int questionNumber;
  final int sourcePage;
  final String subjectId;
  final String topic;
  final String subtopic;
  final int marks;
  final QuestionType questionType;
  final String questionText;
  final String? codeOrTableSnippet;
  final List<QuestionOption> options;
  final List<String> correctOptionIds;
  final double? natAnswer;
  final double natTolerance;
  final VerificationStatus verificationStatus;
  final double classificationConfidence;
  final bool needsClassificationReview;
  final QuestionExplanation? explanation;

  String get formattedCorrectAnswer {
    if (verificationStatus == VerificationStatus.unmatched) {
      return 'Not available';
    }
    if (questionType == QuestionType.nat) {
      if (natAnswer == null) return 'Not available';
      final valueStr = natAnswer! == natAnswer!.roundToDouble()
          ? natAnswer!.toInt().toString()
          : natAnswer!.toStringAsFixed(2);
      if (natTolerance > 0) {
        return '$valueStr (±${natTolerance.toStringAsFixed(2)})';
      }
      return valueStr;
    }
    return correctOptionIds.join(', ');
  }

  /// Evaluates a student's submission against verified or provisional answer.
  /// Returns null when the question has no answer key (`unmatched`).
  bool? evaluateSubmission({
    List<String> selectedOptionIds = const [],
    double? enteredNatValue,
  }) {
    if (verificationStatus == VerificationStatus.unmatched) {
      return null;
    }
    switch (questionType) {
      case QuestionType.mcq:
        if (selectedOptionIds.length != 1 || correctOptionIds.isEmpty) {
          return false;
        }
        return selectedOptionIds.first == correctOptionIds.first;
      case QuestionType.msq:
        final selectedSet = selectedOptionIds.toSet();
        final correctSet = correctOptionIds.toSet();
        return selectedSet.length == correctSet.length &&
            selectedSet.containsAll(correctSet);
      case QuestionType.nat:
        if (enteredNatValue == null || natAnswer == null) return false;
        final diff = (enteredNatValue - natAnswer!).abs();
        return diff <= (natTolerance > 0 ? natTolerance : 0.01);
    }
  }

  Question copyWith({
    String? subjectId,
    String? topic,
    String? subtopic,
    int? marks,
    QuestionType? questionType,
    List<String>? correctOptionIds,
    double? natAnswer,
    VerificationStatus? verificationStatus,
    bool? needsClassificationReview,
    QuestionExplanation? explanation,
  }) {
    return Question(
      id: id,
      paperId: paperId,
      paperTitle: paperTitle,
      branch: branch,
      year: year,
      questionNumber: questionNumber,
      sourcePage: sourcePage,
      subjectId: subjectId ?? this.subjectId,
      topic: topic ?? this.topic,
      subtopic: subtopic ?? this.subtopic,
      marks: marks ?? this.marks,
      questionType: questionType ?? this.questionType,
      questionText: questionText,
      codeOrTableSnippet: codeOrTableSnippet,
      options: options,
      correctOptionIds: correctOptionIds ?? this.correctOptionIds,
      natAnswer: natAnswer ?? this.natAnswer,
      natTolerance: natTolerance,
      verificationStatus: verificationStatus ?? this.verificationStatus,
      classificationConfidence: classificationConfidence,
      needsClassificationReview:
          needsClassificationReview ?? this.needsClassificationReview,
      explanation: explanation ?? this.explanation,
    );
  }
}
