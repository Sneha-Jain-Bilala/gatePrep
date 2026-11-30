import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gateprep/app/app.dart';
import 'package:gateprep/shared/models/question.dart';

void _setSurfaceSize(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

void main() {
  test('Question evaluation supports MCQ, MSQ, and NAT accurately', () {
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

    const nat = Question(
      id: 'q3',
      paperId: 'p1',
      paperTitle: 'GATE 2024',
      branch: 'GATE CSE',
      year: 2024,
      questionNumber: 3,
      sourcePage: 2,
      subjectId: 'dbms',
      topic: 'Indexing',
      subtopic: 'B+ Tree',
      marks: 2,
      questionType: QuestionType.nat,
      questionText: 'Sample NAT',
      natAnswer: 51,
      verificationStatus: VerificationStatus.verifiedOfficial,
    );
    expect(nat.evaluateSubmission(enteredNatValue: 51), isTrue);
    expect(nat.evaluateSubmission(enteredNatValue: 50), isFalse);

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

  testWidgets('Mobile viewport (390x844) uses bottom NavigationBar across all 5 tabs', (
    WidgetTester tester,
  ) async {
    _setSurfaceSize(tester, const Size(390, 844));
    await tester.pumpWidget(
      const ProviderScope(child: GatePrepApp()),
    );
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
    expect(find.text('Preparation Snapshot'), findsOneWidget);

    await tester.tap(find.text('Papers'));
    await tester.pumpAndSettle();
    expect(find.text('Uploaded Papers'), findsOneWidget);

    await tester.tap(find.text('Practice'));
    await tester.pumpAndSettle();
    expect(find.text('Practice Bank'), findsOneWidget);

    await tester.tap(find.text('Performance'));
    await tester.pumpAndSettle();
    expect(find.text('Performance Analytics'), findsOneWidget);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Profile & Settings'), findsOneWidget);
    expect(find.text('Light Theme Active'), findsOneWidget);
    expect(find.text('Dark'), findsNothing);

    final materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(materialApp.themeMode, ThemeMode.light);
    expect(materialApp.darkTheme, isNull);
  });

  testWidgets('Desktop viewport (1440x900) renders extended NavigationRail, split layouts, and CBT Question Navigator', (
    WidgetTester tester,
  ) async {
    _setSurfaceSize(tester, const Size(1440, 900));
    await tester.pumpWidget(
      const ProviderScope(child: GatePrepApp()),
    );
    await tester.pumpAndSettle();

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.text('Preparation Snapshot'), findsOneWidget);

    await tester.tap(find.text('Papers'));
    await tester.pumpAndSettle();
    expect(find.text('Uploaded Papers'), findsOneWidget);

    await tester.tap(find.text('Practice'));
    await tester.pumpAndSettle();
    expect(find.text('Practice Bank'), findsOneWidget);

    await tester.tap(find.text('Performance'));
    await tester.pumpAndSettle();
    expect(find.text('Performance Analytics'), findsOneWidget);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Profile & Settings'), findsOneWidget);

    // Logout to verify desktop AuthScreen split view, then sign back in
    await tester.tap(find.text('Log Out'));
    await tester.pumpAndSettle();
    expect(find.text('PDF & Official Answer Key Parsing'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Sign In'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    // Open QuestionAttemptScreen and verify desktop split-pane navigator & NAT submission
    await tester.tap(find.text('Resume Practice'));
    await tester.pumpAndSettle();

    expect(find.text('Question Navigator'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '18');
    await tester.pump();

    await tester.tap(find.text('Submit Answer'));
    await tester.pumpAndSettle();

    expect(find.text('Correct Answer!'), findsOneWidget);
    expect(find.text('Verified: Official Answer Key'), findsOneWidget);
    expect(find.text('AI Explanation (Groq)'), findsOneWidget);
  });
}
