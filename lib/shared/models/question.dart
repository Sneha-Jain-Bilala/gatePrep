import 'dart:convert';

/// Question types from PRD Section 4.8.
enum QuestionType { mcq, msq, nat }

extension QuestionTypeX on QuestionType {
  String get apiValue => name;

  static QuestionType fromApi(String? value) {
    switch (value?.toLowerCase()) {
      case 'msq':
        return QuestionType.msq;
      case 'nat':
        return QuestionType.nat;
      case 'mcq':
      default:
        return QuestionType.mcq;
    }
  }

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
  String get apiValue {
    switch (this) {
      case VerificationStatus.unmatched:
        return 'unmatched';
      case VerificationStatus.provisional:
        return 'provisional';
      case VerificationStatus.needsReview:
        return 'needs_review';
      case VerificationStatus.verifiedOfficial:
        return 'verified_official';
      case VerificationStatus.verifiedManual:
        return 'verified_manual';
    }
  }

  static VerificationStatus fromApi(String? value) {
    switch (value) {
      case 'verified_official':
      case 'verifiedOfficial':
        return VerificationStatus.verifiedOfficial;
      case 'verified_manual':
      case 'verifiedManual':
        return VerificationStatus.verifiedManual;
      case 'provisional':
        return VerificationStatus.provisional;
      case 'needs_review':
      case 'needsReview':
        return VerificationStatus.needsReview;
      case 'unmatched':
      default:
        return VerificationStatus.unmatched;
    }
  }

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

  factory QuestionOption.fromMap(Map<String, dynamic> map) {
    return QuestionOption(
      id: (map['id'] ?? '').toString(),
      text: (map['text'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toMap() => {'id': id, 'text': text};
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
    this.promptVersion = 'v1',
    this.isAvailable = true,
    this.isSaved = true,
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
  final String promptVersion;
  final bool isAvailable;
  final bool isSaved;

  QuestionExplanation copyWith({bool? isSaved}) {
    return QuestionExplanation(
      simpleExplanation: simpleExplanation,
      stepByStepSolution: stepByStepSolution,
      formulasUsed: formulasUsed,
      whyOtherOptionsAreWrong: whyOtherOptionsAreWrong,
      memoryTip: memoryTip,
      commonMistake: commonMistake,
      relatedConcepts: relatedConcepts,
      provider: provider,
      model: model,
      promptVersion: promptVersion,
      isAvailable: isAvailable,
      isSaved: isSaved ?? this.isSaved,
    );
  }

  factory QuestionExplanation.fromMap(
    Map<String, dynamic> map, {
    bool isSaved = true,
  }) {
    final status = (map['generationStatus'] ?? 'completed').toString();
    return QuestionExplanation(
      simpleExplanation: (map['simpleExplanation'] ?? '').toString(),
      stepByStepSolution: _decodeStringList(map['stepByStepSolution']),
      formulasUsed: _decodeStringList(map['formulas']),
      whyOtherOptionsAreWrong: _decodeStringMap(map['optionExplanations']),
      memoryTip: (map['memoryTip'] ?? '').toString(),
      commonMistake: (map['commonMistake'] ?? '').toString(),
      relatedConcepts: _decodeStringList(map['relatedConcepts']),
      provider: (map['provider'] ?? 'Groq').toString(),
      model: (map['model'] ?? 'llama-3.3-70b-versatile').toString(),
      promptVersion: (map['promptVersion'] ?? 'v1').toString(),
      isAvailable: status == 'completed',
      isSaved: isSaved,
    );
  }

  Map<String, dynamic> toMap({
    required String ownerId,
    required String questionId,
  }) {
    final now = DateTime.now().toUtc().toIso8601String();
    return {
      'ownerId': ownerId,
      'questionId': questionId,
      'simpleExplanation': simpleExplanation,
      'stepByStepSolution': jsonEncode(stepByStepSolution),
      'formulas': jsonEncode(formulasUsed),
      'optionExplanations': jsonEncode(whyOtherOptionsAreWrong),
      'memoryTip': memoryTip,
      'commonMistake': commonMistake,
      'relatedConcepts': jsonEncode(relatedConcepts),
      'provider': provider,
      'model': model,
      'promptVersion': promptVersion,
      'generationStatus': isAvailable ? 'completed' : 'unavailable',
      'createdAt': now,
      'updatedAt': now,
    };
  }
}

/// Question entity matching PRD Section 7.5.
class Question {
  const Question({
    required this.id,
    this.ownerId = '',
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
    this.diagramFileIds = const [],
    this.correctOptionIds = const [],
    this.natAnswer,
    this.natTolerance = 0.0,
    this.answerSource,
    required this.verificationStatus,
    this.extractionConfidence = 1.0,
    this.classificationConfidence = 0.95,
    this.needsClassificationReview = false,
    this.explanation,
  });

  final String id;
  final String ownerId;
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
  final List<String> diagramFileIds;
  final List<String> correctOptionIds;
  final double? natAnswer;
  final double natTolerance;
  final String? answerSource;
  final VerificationStatus verificationStatus;
  final double extractionConfidence;
  final double classificationConfidence;
  final bool needsClassificationReview;
  final QuestionExplanation? explanation;

  factory Question.fromMap(
    Map<String, dynamic> map, {
    String? id,
    QuestionExplanation? explanation,
  }) {
    final optionsRaw = _decodeDynamic(map['options']);
    final parsedOptions = <QuestionOption>[];
    if (optionsRaw is List) {
      for (final item in optionsRaw) {
        if (item is Map<String, dynamic>) {
          parsedOptions.add(QuestionOption.fromMap(item));
        } else if (item is Map) {
          parsedOptions.add(
            QuestionOption.fromMap(Map<String, dynamic>.from(item)),
          );
        }
      }
    }

    final answerRaw = _decodeDynamic(map['correctAnswer']);
    var correctOptionIds = <String>[];
    double? natAnswer;
    var natTolerance = 0.0;
    if (answerRaw is Map) {
      final optionIdsRaw = answerRaw['optionIds'];
      if (optionIdsRaw is List) {
        correctOptionIds = optionIdsRaw.map((e) => e.toString()).toList();
      }
      natAnswer = (answerRaw['natAnswer'] as num?)?.toDouble();
      natTolerance = (answerRaw['natTolerance'] as num?)?.toDouble() ?? 0.0;
    }

    final year = (map['year'] as num?)?.toInt() ?? DateTime.now().year;
    final branch = (map['branch'] ?? 'GATE CSE').toString();

    return Question(
      id: id ?? (map[r'$id'] ?? '').toString(),
      ownerId: (map['ownerId'] ?? '').toString(),
      paperId: (map['paperId'] ?? '').toString(),
      paperTitle: (map['paperTitle'] ?? '$branch $year').toString(),
      branch: branch,
      year: year,
      questionNumber: (map['questionNumber'] as num?)?.toInt() ?? 1,
      sourcePage: (map['sourcePage'] as num?)?.toInt() ?? 1,
      subjectId: (map['subjectId'] ?? 'os').toString(),
      topic: (map['topicId'] ?? map['topic'] ?? 'General').toString(),
      subtopic: (map['subtopicId'] ?? map['subtopic'] ?? 'General').toString(),
      marks: (map['marks'] as num?)?.toInt() ?? 1,
      questionType: QuestionTypeX.fromApi(map['questionType']?.toString()),
      questionText: (map['questionText'] ?? '').toString(),
      codeOrTableSnippet: map['codeOrTableSnippet']?.toString(),
      options: parsedOptions,
      diagramFileIds: (map['diagramFileIds'] as List?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      correctOptionIds: correctOptionIds,
      natAnswer: natAnswer,
      natTolerance: natTolerance,
      answerSource: map['answerSource']?.toString(),
      verificationStatus: VerificationStatusX.fromApi(
        map['verificationStatus']?.toString(),
      ),
      extractionConfidence:
          (map['extractionConfidence'] as num?)?.toDouble() ?? 1.0,
      classificationConfidence:
          (map['classificationConfidence'] as num?)?.toDouble() ?? 0.95,
      needsClassificationReview:
          map['needsClassificationReview'] as bool? ?? false,
      explanation: explanation,
    );
  }

  Map<String, dynamic> toMap() {
    final now = DateTime.now().toUtc().toIso8601String();
    return {
      'ownerId': ownerId,
      'paperId': paperId,
      'paperTitle': paperTitle,
      'branch': branch,
      'year': year,
      'questionNumber': questionNumber,
      'sourcePage': sourcePage,
      'subjectId': subjectId,
      'topicId': topic,
      'subtopicId': subtopic,
      'marks': marks,
      'questionType': questionType.apiValue,
      'questionText': questionText,
      if (codeOrTableSnippet != null) 'codeOrTableSnippet': codeOrTableSnippet,
      'options': jsonEncode(options.map((o) => o.toMap()).toList()),
      'diagramFileIds': diagramFileIds,
      'correctAnswer': jsonEncode({
        'optionIds': correctOptionIds,
        if (natAnswer != null) 'natAnswer': natAnswer,
        'natTolerance': natTolerance,
      }),
      if (answerSource != null) 'answerSource': answerSource,
      'verificationStatus': verificationStatus.apiValue,
      'extractionConfidence': extractionConfidence,
      'classificationConfidence': classificationConfidence,
      'needsClassificationReview': needsClassificationReview,
      'createdAt': now,
      'updatedAt': now,
    };
  }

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
      ownerId: ownerId,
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
      diagramFileIds: diagramFileIds,
      correctOptionIds: correctOptionIds ?? this.correctOptionIds,
      natAnswer: natAnswer ?? this.natAnswer,
      natTolerance: natTolerance,
      answerSource: answerSource,
      verificationStatus: verificationStatus ?? this.verificationStatus,
      extractionConfidence: extractionConfidence,
      classificationConfidence: classificationConfidence,
      needsClassificationReview:
          needsClassificationReview ?? this.needsClassificationReview,
      explanation: explanation ?? this.explanation,
    );
  }
}

Object? _decodeDynamic(Object? raw) {
  if (raw == null) return null;
  if (raw is String) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    try {
      return jsonDecode(trimmed);
    } catch (_) {
      return null;
    }
  }
  return raw;
}

List<String> _decodeStringList(Object? raw) {
  final decoded = _decodeDynamic(raw);
  if (decoded is List) {
    return decoded.map((e) => e.toString()).toList();
  }
  return const [];
}

Map<String, String> _decodeStringMap(Object? raw) {
  final decoded = _decodeDynamic(raw);
  if (decoded is Map) {
    return decoded.map((k, v) => MapEntry(k.toString(), v.toString()));
  }
  return const {};
}
