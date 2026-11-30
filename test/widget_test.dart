import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gateprep/app/app.dart';
import 'package:gateprep/features/auth/data/auth_provider.dart';
import 'package:gateprep/features/papers/data/papers_provider.dart';
import 'package:gateprep/features/practice/data/questions_provider.dart';
import 'package:gateprep/shared/models/app_user.dart';
import 'package:gateprep/shared/models/attempt_record.dart';
import 'package:gateprep/shared/models/question.dart';
import 'package:gateprep/shared/models/uploaded_paper.dart';

void _setSurfaceSize(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

class _TestAuthNotifier extends AuthNotifier {
  _TestAuthNotifier(this._initialUser);

  final AppUser? _initialUser;

  @override
  AuthState build() => AuthState(user: _initialUser);

  @override
  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    state = AuthState(
      user: AppUser(
        userId: 'test_user_1',
        displayName: 'Test Student',
        email: email,
        targetBranch: 'GATE CSE',
      ),
    );
    return true;
  }

  @override
  Future<void> logout() async {
    state = const AuthState();
  }
}

class _TestPapersNotifier extends PapersNotifier {
  _TestPapersNotifier(this._initialPapers);

  final List<UploadedPaper> _initialPapers;

  @override
  List<UploadedPaper> build() => _initialPapers;
}

class _TestQuestionsNotifier extends QuestionsNotifier {
  _TestQuestionsNotifier(this._initialQuestions);

  final List<Question> _initialQuestions;
  int fetchCalls = 0;

  @override
  List<Question> build() => _initialQuestions;

  @override
  Future<QuestionExplanation> fetchGroqExplanation(
    String questionId, {
    bool forceRegenerate = false,
  }) async {
    final existing = state.firstWhere((q) => q.id == questionId).explanation;
    if (!forceRegenerate && existing != null && existing.isSaved) {
      return existing;
    }
    fetchCalls++;
    return const QuestionExplanation(
      simpleExplanation: 'Tag = Total bits - Index bits - Block Offset bits.',
      stepByStepSolution: ['32 - 8 - 6 = 18'],
      formulasUsed: ['Tag = 32 - Index - Offset'],
      whyOtherOptionsAreWrong: {},
      memoryTip: 'Compute Offset first, then Sets, then Tag.',
      commonMistake: 'Forgetting to divide by associativity.',
      relatedConcepts: ['Cache Mapping'],
      isSaved: false,
    );
  }

  @override
  Future<QuestionExplanation> saveGroqExplanation({
    required String questionId,
    required QuestionExplanation explanation,
  }) async {
    final saved = explanation.copyWith(isSaved: true);
    state = [
      for (final q in state)
        if (q.id == questionId) q.copyWith(explanation: saved) else q,
    ];
    return saved;
  }
}

class _TestBookmarksNotifier extends BookmarksNotifier {
  @override
  Set<String> build() => <String>{};
}

class _TestMarkedNotifier extends MarkedForReviewNotifier {
  @override
  Set<String> build() => <String>{};
}

class _TestAttemptsNotifier extends AttemptsNotifier {
  @override
  List<AttemptRecord> build() => const [];

  @override
  Future<void> recordAttempt({
    required String questionId,
    required String selectedAnswerDisplay,
    required bool? isCorrect,
    int? timeTakenSeconds,
  }) async {
    state = [
      AttemptRecord(
        id: 'att_test_${state.length + 1}',
        questionId: questionId,
        selectedAnswerDisplay: selectedAnswerDisplay,
        isCorrect: isCorrect,
        attemptedAt: DateTime.now(),
        timeTakenSeconds: timeTakenSeconds,
      ),
      ...state,
    ];
  }
}

const _testUser = AppUser(
  userId: 'test_user_1',
  displayName: 'Test Student',
  email: 'student@example.com',
  targetBranch: 'GATE CSE',
);

final _testPaper = UploadedPaper(
  id: 'paper_1',
  ownerId: 'test_user_1',
  examName: 'GATE CSE',
  branch: 'GATE CSE',
  year: 2024,
  session: 'Set 1',
  questionPdfFileId: 'file_1',
  questionPdfName: 'GATE_2024.pdf',
  questionPdfSizeMb: 2.5,
  status: PaperProcessingStatus.completed,
  totalQuestions: 1,
  uploadedAt: DateTime(2025, 1, 1),
);

const _testNatQuestion = Question(
  id: 'q_test_nat',
  ownerId: 'test_user_1',
  paperId: 'paper_1',
  paperTitle: 'GATE CSE 2024',
  branch: 'GATE CSE',
  year: 2024,
  questionNumber: 17,
  sourcePage: 6,
  subjectId: 'coa',
  topic: 'Memory Hierarchy',
  subtopic: 'Cache Mapping',
  marks: 2,
  questionType: QuestionType.nat,
  questionText: 'Calculate the number of TAG bits in the physical address.',
  natAnswer: 18,
  verificationStatus: VerificationStatus.verifiedOfficial,
);

void main() {
  test('Question evaluation and Appwrite map serialization', () {
    const mcq = Question(
      id: 'q1',
      paperId: 'p1',
      paperTitle: 'GATE 2024',
      branch: 'GATE CSE',
      year: 2024,
      questionNumber: 1,
      sourcePage: 1,
      subjectId: 'os',
      topic: 'Deadlocks',
      subtopic: 'Banker',
      marks: 2,
      questionType: QuestionType.mcq,
      questionText: 'Sample MCQ',
      correctOptionIds: ['B'],
      verificationStatus: VerificationStatus.verifiedOfficial,
    );
    expect(mcq.evaluateSubmission(selectedOptionIds: ['B']), isTrue);
    expect(mcq.evaluateSubmission(selectedOptionIds: ['A']), isFalse);

    const msq = Question(
      id: 'q2',
      paperId: 'p1',
      paperTitle: 'GATE 2024',
      branch: 'GATE CSE',
      year: 2024,
      questionNumber: 2,
      sourcePage: 1,
      subjectId: 'algo',
      topic: 'Graphs',
      subtopic: 'Dijkstra',
      marks: 2,
      questionType: QuestionType.msq,
      questionText: 'Sample MSQ',
      correctOptionIds: ['A', 'C'],
      verificationStatus: VerificationStatus.verifiedOfficial,
    );
    expect(msq.evaluateSubmission(selectedOptionIds: ['C', 'A']), isTrue);
    expect(msq.evaluateSubmission(selectedOptionIds: ['A']), isFalse);

    expect(_testNatQuestion.evaluateSubmission(enteredNatValue: 18), isTrue);
    expect(_testNatQuestion.evaluateSubmission(enteredNatValue: 16), isFalse);

    final roundTrip = Question.fromMap(_testNatQuestion.toMap(), id: 'q_test_nat');
    expect(roundTrip.natAnswer, 18);
    expect(roundTrip.verificationStatus, VerificationStatus.verifiedOfficial);
    expect(roundTrip.subjectId, 'coa');

    const unmatched = Question(
      id: 'q4',
      paperId: 'p1',
      paperTitle: 'GATE 2024',
      branch: 'GATE CSE',
      year: 2024,
      questionNumber: 4,
      sourcePage: 2,
      subjectId: 'ga',
      topic: 'Percentages',
      subtopic: 'Percentages',
      marks: 1,
      questionType: QuestionType.nat,
      questionText: 'Unverified NAT',
      natAnswer: 20,
      verificationStatus: VerificationStatus.unmatched,
    );
    expect(unmatched.evaluateSubmission(enteredNatValue: 20), isNull);
  });

  testWidgets('Unauthenticated startup routes to AuthScreen and ForgotPassword route', (
    WidgetTester tester,
  ) async {
    _setSurfaceSize(tester, const Size(390, 844));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith(() => _TestAuthNotifier(null)),
          papersProvider.overrideWith(() => _TestPapersNotifier(const [])),
          questionsProvider.overrideWith(() => _TestQuestionsNotifier(const [])),
          bookmarksProvider.overrideWith(_TestBookmarksNotifier.new),
          markedForReviewProvider.overrideWith(_TestMarkedNotifier.new),
          attemptsProvider.overrideWith(_TestAttemptsNotifier.new),
        ],
        child: const GatePrepApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('GATE PYQ Analyzer'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Sign In'), findsOneWidget);

    await tester.tap(find.text('Forgot password?'));
    await tester.pumpAndSettle();
    expect(find.text('Appwrite Password Recovery'), findsOneWidget);
  });

  testWidgets('Mobile viewport (390x844) handles empty Appwrite state & route navigation', (
    WidgetTester tester,
  ) async {
    _setSurfaceSize(tester, const Size(390, 844));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith(() => _TestAuthNotifier(_testUser)),
          papersProvider.overrideWith(() => _TestPapersNotifier(const [])),
          questionsProvider.overrideWith(() => _TestQuestionsNotifier(const [])),
          bookmarksProvider.overrideWith(_TestBookmarksNotifier.new),
          markedForReviewProvider.overrideWith(_TestMarkedNotifier.new),
          attemptsProvider.overrideWith(_TestAttemptsNotifier.new),
        ],
        child: const GatePrepApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Upload your first GATE PYQ paper'), findsOneWidget);

    await tester.tap(find.text('Papers'));
    await tester.pumpAndSettle();
    expect(find.text('Uploaded Papers'), findsOneWidget);

    await tester.tap(find.text('Upload PDF'));
    await tester.pumpAndSettle();
    expect(find.text('Upload GATE Paper'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Practice'));
    await tester.pumpAndSettle();
    expect(find.text('Practice Bank'), findsOneWidget);

    await tester.tap(find.text('Performance'));
    await tester.pumpAndSettle();
    expect(find.text('Performance Analytics'), findsOneWidget);

    await tester.ensureVisible(find.text('View All'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('View All'));
    await tester.pumpAndSettle();
    expect(find.text('Attempt History (0)'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Profile & Settings'), findsOneWidget);
    expect(find.text('Light Theme Active'), findsOneWidget);
  });

  testWidgets('Groq explanation is unsaved until user clicks Save Explanation, and refetches if unsaved', (
    WidgetTester tester,
  ) async {
    _setSurfaceSize(tester, const Size(1440, 900));
    final questionsNotifier = _TestQuestionsNotifier([_testNatQuestion]);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith(() => _TestAuthNotifier(_testUser)),
          papersProvider.overrideWith(() => _TestPapersNotifier([_testPaper])),
          questionsProvider.overrideWith(() => questionsNotifier),
          bookmarksProvider.overrideWith(_TestBookmarksNotifier.new),
          markedForReviewProvider.overrideWith(_TestMarkedNotifier.new),
          attemptsProvider.overrideWith(_TestAttemptsNotifier.new),
        ],
        child: const GatePrepApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Navigate to question, submit answer, and verify unsaved explanation appears
    await tester.tap(find.text('Resume Practice'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), '18');
    await tester.pump();
    await tester.tap(find.text('Submit Answer'));
    await tester.pumpAndSettle();

    expect(questionsNotifier.fetchCalls, 1);
    expect(find.text('AI Explanation (Groq)'), findsOneWidget);
    expect(find.text('Unsaved · Re-fetches next time'), findsOneWidget);
    expect(find.text('Save Explanation'), findsOneWidget);

    // Leave without saving and re-open -> should fetch from Groq again
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Resume Practice'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), '18');
    await tester.pump();
    await tester.tap(find.text('Submit Answer'));
    await tester.pumpAndSettle();

    expect(questionsNotifier.fetchCalls, 2);

    // Now click Save Explanation -> marks as saved and persists
    await tester.tap(find.text('Save Explanation'));
    await tester.pumpAndSettle();
    expect(find.text('Saved in Appwrite'), findsOneWidget);
    expect(find.text('Save Explanation'), findsNothing);

    // Leave and reopen -> uses saved explanation without re-fetching
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Resume Practice'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), '18');
    await tester.pump();
    await tester.tap(find.text('Submit Answer'));
    await tester.pumpAndSettle();

    expect(questionsNotifier.fetchCalls, 2);
    expect(find.text('Saved in Appwrite'), findsOneWidget);
  });
}
