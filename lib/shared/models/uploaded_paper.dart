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
    required this.questionPdfName,
    required this.questionPdfSizeMb,
    this.answerKeyPdfName,
    required this.status,
    this.progress = 100,
    this.statusMessage = '',
    this.errorMessage,
    required this.totalQuestions,
    this.uncertainCount = 0,
    required this.uploadedAt,
  });

  final String id;
  final String ownerId;
  final String examName;
  final String branch;
  final int year;
  final String session;
  final String questionPdfName;
  final double questionPdfSizeMb;
  final String? answerKeyPdfName;
  final PaperProcessingStatus status;
  final int progress;
  final String statusMessage;
  final String? errorMessage;
  final int totalQuestions;
  final int uncertainCount;
  final DateTime uploadedAt;

  String get displayTitle => '$examName $year${session.isEmpty ? '' : ' ($session)'}';

  UploadedPaper copyWith({
    String? answerKeyPdfName,
    PaperProcessingStatus? status,
    int? progress,
    String? statusMessage,
    String? errorMessage,
    int? totalQuestions,
    int? uncertainCount,
  }) {
    return UploadedPaper(
      id: id,
      ownerId: ownerId,
      examName: examName,
      branch: branch,
      year: year,
      session: session,
      questionPdfName: questionPdfName,
      questionPdfSizeMb: questionPdfSizeMb,
      answerKeyPdfName: answerKeyPdfName ?? this.answerKeyPdfName,
      status: status ?? this.status,
      progress: progress ?? this.progress,
      statusMessage: statusMessage ?? this.statusMessage,
      errorMessage: errorMessage,
      totalQuestions: totalQuestions ?? this.totalQuestions,
      uncertainCount: uncertainCount ?? this.uncertainCount,
      uploadedAt: uploadedAt,
    );
  }
}
