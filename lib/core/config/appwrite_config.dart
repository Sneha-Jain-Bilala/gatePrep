/// Centralized Appwrite & backend configuration matching PRD Section 7 & 10.4.
///
/// Values can be supplied at build/run time via `--dart-define`:
/// ```
/// flutter run \
///   --dart-define=APPWRITE_ENDPOINT=https://your-appwrite.example.com/v1 \
///   --dart-define=APPWRITE_PROJECT_ID=your_project_id \
///   --dart-define=BACKEND_API_URL=https://your-fastapi.example.com
/// ```
class AppwriteConfig {
  AppwriteConfig._();

  static const String endpoint = String.fromEnvironment(
    'APPWRITE_ENDPOINT',
    defaultValue: 'https://prod-backend.sgsitsconnect.com/v1',
  );

  static const String projectId = String.fromEnvironment(
    'APPWRITE_PROJECT_ID',
    defaultValue: 'gateprep',
  );

  /// Optional Python FastAPI base URL for async PDF extraction & Groq calls.
  static const String backendApiUrl = String.fromEnvironment(
    'BACKEND_API_URL',
    defaultValue: '',
  );

  static const bool selfSigned = bool.fromEnvironment(
    'APPWRITE_SELF_SIGNED',
    defaultValue: false,
  );

  // Database ID
  static const String databaseId = String.fromEnvironment(
    'APPWRITE_DATABASE_ID',
    defaultValue: 'gateprep_db',
  );

  // Collection IDs matching PRD Section 7.1 – 7.9
  static const String userProfilesCollectionId = 'user_profiles';
  static const String uploadedPapersCollectionId = 'uploaded_papers';
  static const String subjectsCollectionId = 'subjects';
  static const String topicsCollectionId = 'topics';
  static const String questionsCollectionId = 'questions';
  static const String questionExplanationsCollectionId = 'question_explanations';
  static const String userAttemptsCollectionId = 'user_attempts';
  static const String bookmarksCollectionId = 'bookmarks';
  static const String processingJobsCollectionId = 'processing_jobs';

  // Storage Bucket IDs matching PRD Section 7.10
  static const String paperPdfsBucketId = 'paper_pdfs';
  static const String questionDiagramsBucketId = 'question_diagrams';

  // Appwrite Function IDs
  static const String groqExplainFunctionId = 'groq-explain';
  static const String processPaperFunctionId = 'process-paper';

  static bool get isConfigured =>
      endpoint.trim().isNotEmpty && projectId.trim().isNotEmpty;

  static bool get hasBackendApi => backendApiUrl.trim().isNotEmpty;
}
