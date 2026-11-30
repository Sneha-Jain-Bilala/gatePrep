/// Paper processing states from PRD Section 4.3.
enum PaperProcessingStatus {
  uploaded,
  queued,
  extracting,
  classifying,
  matchingAnswers,
  completed,
  needsReview,
  failed,
}

extension PaperProcessingStatusX on PaperProcessingStatus {
  String get apiValue {
    switch (this) {
      case PaperProcessingStatus.uploaded:
        return 'uploaded';
      case PaperProcessingStatus.queued:
        return 'queued';
      case PaperProcessingStatus.extracting:
        return 'extracting';
      case PaperProcessingStatus.classifying:
        return 'classifying';
      case PaperProcessingStatus.matchingAnswers:
        return 'matching_answers';
      case PaperProcessingStatus.completed:
        return 'completed';
      case PaperProcessingStatus.needsReview:
        return 'needs_review';
      case PaperProcessingStatus.failed:
        return 'failed';
    }
  }

  static PaperProcessingStatus fromApi(String? value) {
    switch (value) {
      case 'uploaded':
        return PaperProcessingStatus.uploaded;
      case 'queued':
        return PaperProcessingStatus.queued;
      case 'extracting':
        return PaperProcessingStatus.extracting;
      case 'classifying':
        return PaperProcessingStatus.classifying;
      case 'matching_answers':
      case 'matchingAnswers':
        return PaperProcessingStatus.matchingAnswers;
      case 'completed':
        return PaperProcessingStatus.completed;
      case 'needs_review':
      case 'needsReview':
        return PaperProcessingStatus.needsReview;
      case 'failed':
        return PaperProcessingStatus.failed;
      default:
        return PaperProcessingStatus.uploaded;
    }
  }

  String get label {
    switch (this) {
      case PaperProcessingStatus.uploaded:
        return 'Uploaded';
      case PaperProcessingStatus.queued:
        return 'Queued';
      case PaperProcessingStatus.extracting:
        return 'Extracting';
      case PaperProcessingStatus.classifying:
        return 'Classifying';
      case PaperProcessingStatus.matchingAnswers:
        return 'Matching Answers';
      case PaperProcessingStatus.completed:
        return 'Completed';
      case PaperProcessingStatus.needsReview:
        return 'Needs Review';
      case PaperProcessingStatus.failed:
        return 'Failed';
    }
  }

  bool get isInProgress =>
      this == PaperProcessingStatus.uploaded ||
      this == PaperProcessingStatus.queued ||
      this == PaperProcessingStatus.extracting ||
      this == PaperProcessingStatus.classifying ||
      this == PaperProcessingStatus.matchingAnswers;
}

/// Uploaded GATE paper metadata matching PRD Section 7.2 & 7.9.
class UploadedPaper {
  const UploadedPaper({
    required this.id,
    required this.ownerId,
    required this.examName,
    required this.branch,
    required this.year,
    required this.session,
    this.questionPdfFileId = '',
    required this.questionPdfName,
    required this.questionPdfSizeMb,
    this.answerKeyPdfFileId,
    this.answerKeyPdfName,
    required this.status,
    this.processingJobId,
    this.processingVersion = 1,
    this.progress = 100,
    this.statusMessage = '',
    this.errorMessage,
    required this.totalQuestions,
    this.uncertainCount = 0,
    required this.uploadedAt,
    this.updatedAt,
  });

  final String id;
  final String ownerId;
  final String examName;
  final String branch;
  final int year;
  final String session;
  final String questionPdfFileId;
  final String questionPdfName;
  final double questionPdfSizeMb;
  final String? answerKeyPdfFileId;
  final String? answerKeyPdfName;
  final PaperProcessingStatus status;
  final String? processingJobId;
  final int processingVersion;
  final int progress;
  final String statusMessage;
  final String? errorMessage;
  final int totalQuestions;
  final int uncertainCount;
  final DateTime uploadedAt;
  final DateTime? updatedAt;

  String get displayTitle =>
      '$examName $year${session.isEmpty ? '' : ' ($session)'}';

  factory UploadedPaper.fromMap(Map<String, dynamic> map, {String? id}) {
    return UploadedPaper(
      id: id ?? (map[r'$id'] ?? '').toString(),
      ownerId: (map['ownerId'] ?? '').toString(),
      examName: (map['examName'] ?? 'GATE CSE').toString(),
      branch: (map['branch'] ?? 'GATE CSE').toString(),
      year: (map['year'] as num?)?.toInt() ?? DateTime.now().year,
      session: (map['session'] ?? '').toString(),
      questionPdfFileId: (map['questionPdfFileId'] ?? '').toString(),
      questionPdfName:
          (map['questionPdfName'] ?? 'QuestionPaper.pdf').toString(),
      questionPdfSizeMb:
          (map['questionPdfSizeMb'] as num?)?.toDouble() ?? 0.0,
      answerKeyPdfFileId: map['answerKeyPdfFileId']?.toString(),
      answerKeyPdfName: map['answerKeyPdfName']?.toString(),
      status: PaperProcessingStatusX.fromApi(
        map['processingStatus']?.toString(),
      ),
      processingJobId: map['processingJobId']?.toString(),
      processingVersion: (map['processingVersion'] as num?)?.toInt() ?? 1,
      progress: (map['progress'] as num?)?.toInt() ?? 0,
      statusMessage: (map['statusMessage'] ?? '').toString(),
      errorMessage: map['errorMessage']?.toString(),
      totalQuestions: (map['totalQuestions'] as num?)?.toInt() ?? 0,
      uncertainCount: (map['uncertainCount'] as num?)?.toInt() ?? 0,
      uploadedAt: DateTime.tryParse(
            (map['createdAt'] ?? map[r'$createdAt'] ?? '').toString(),
          ) ??
          DateTime.now(),
      updatedAt: DateTime.tryParse(
        (map['updatedAt'] ?? map[r'$updatedAt'] ?? '').toString(),
      ),
    );
  }

  Map<String, dynamic> toMap() {
    final now = DateTime.now().toUtc().toIso8601String();
    return {
      'ownerId': ownerId,
      'examName': examName,
      'branch': branch,
      'year': year,
      'session': session,
      'questionPdfFileId': questionPdfFileId,
      'questionPdfName': questionPdfName,
      'questionPdfSizeMb': questionPdfSizeMb,
      if (answerKeyPdfFileId != null) 'answerKeyPdfFileId': answerKeyPdfFileId,
      if (answerKeyPdfName != null) 'answerKeyPdfName': answerKeyPdfName,
      'processingStatus': status.apiValue,
      if (processingJobId != null) 'processingJobId': processingJobId,
      'processingVersion': processingVersion,
      'progress': progress,
      'statusMessage': statusMessage,
      if (errorMessage != null) 'errorMessage': errorMessage,
      'totalQuestions': totalQuestions,
      'uncertainCount': uncertainCount,
      'createdAt': uploadedAt.toUtc().toIso8601String(),
      'updatedAt': (updatedAt ?? DateTime.now()).toUtc().toIso8601String(),
      if (updatedAt == null) 'updatedAt': now,
    };
  }

  UploadedPaper copyWith({
    String? answerKeyPdfFileId,
    String? answerKeyPdfName,
    PaperProcessingStatus? status,
    String? processingJobId,
    int? processingVersion,
    int? progress,
    String? statusMessage,
    String? errorMessage,
    bool clearErrorMessage = false,
    int? totalQuestions,
    int? uncertainCount,
    DateTime? updatedAt,
  }) {
    return UploadedPaper(
      id: id,
      ownerId: ownerId,
      examName: examName,
      branch: branch,
      year: year,
      session: session,
      questionPdfFileId: questionPdfFileId,
      questionPdfName: questionPdfName,
      questionPdfSizeMb: questionPdfSizeMb,
      answerKeyPdfFileId: answerKeyPdfFileId ?? this.answerKeyPdfFileId,
      answerKeyPdfName: answerKeyPdfName ?? this.answerKeyPdfName,
      status: status ?? this.status,
      processingJobId: processingJobId ?? this.processingJobId,
      processingVersion: processingVersion ?? this.processingVersion,
      progress: progress ?? this.progress,
      statusMessage: statusMessage ?? this.statusMessage,
      errorMessage:
          clearErrorMessage ? null : (errorMessage ?? this.errorMessage),
      totalQuestions: totalQuestions ?? this.totalQuestions,
      uncertainCount: uncertainCount ?? this.uncertainCount,
      uploadedAt: uploadedAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
