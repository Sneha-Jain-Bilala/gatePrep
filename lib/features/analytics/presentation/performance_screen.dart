import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/constants/gate_taxonomy.dart';
import '../../../shared/models/attempt_record.dart';
import '../../../shared/models/question.dart';
import '../../../shared/widgets/responsive_layout.dart';
import '../../../shared/widgets/section_header.dart';
import '../../../shared/widgets/status_pill.dart';
import '../../practice/data/questions_provider.dart';
import '../data/analytics_provider.dart';

/// Performance Analytics recreated with ui-ux-pro-max chart accessibility rules:
/// qualitative tier labels paired with colors on every accuracy indicator.
class PerformanceScreen extends ConsumerWidget {
  const PerformanceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(analyticsSummaryProvider);
    final attempts = ref.watch(attemptsProvider);
    final questions = ref.watch(questionsProvider);

    final questionMap = <String, Question>{for (final q in questions) q.id: q};
    final textTheme = Theme.of(context).textTheme;

    final subjectAccuracyCard = Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionHeader(
              title: 'Subject-Wise Accuracy',
              subtitle: 'Target threshold: 75% (Strong >=75%, Moderate 55–74%, Weak <55%)',
            ),
            const SizedBox(height: 14),
            if (summary.subjectStats.isEmpty)
              const Text('No subject data recorded yet.')
            else
              ...summary.subjectStats.map((stat) {
                final hasAttempts = stat.attemptedCount > 0;
                final color = hasAttempts
                    ? _accuracyColor(stat.accuracy)
                    : AppTheme.inkSubtle;
                final tierLabel = !hasAttempts
                    ? 'Not attempted'
                    : '${stat.accuracy.round()}% · ${_tierName(stat.accuracy)} (${stat.correctCount}/${stat.attemptedCount})';

                return Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () =>
                        context.go('/practice/subject/${stat.subject.id}'),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                stat.subject.name,
                                style: textTheme.titleSmall,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              tierLabel,
                              style: textTheme.labelMedium?.copyWith(
                                color: color,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: hasAttempts ? stat.accuracy / 100 : 0,
                            minHeight: 8,
                            backgroundColor: AppTheme.mutedSurface,
                            color: color,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );

    final revisionRecommendationsCard = Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionHeader(
              title: 'Revision Recommendations',
              subtitle:
                  'Recommendations are based strictly on your recorded attempts.',
            ),
            const SizedBox(height: 12),
            if (summary.weakTopics.isEmpty)
              const Text(
                'Great job! No topics currently below 75% accuracy.',
              )
            else ...[
              ...summary.weakTopics.map((topic) {
                final isCritical = topic.accuracy < 55;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(topic.topic, style: textTheme.titleSmall),
                            Text(
                              '${topic.subjectName} · ${topic.correctCount}/${topic.attemptedCount} correct',
                              style: textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      StatusPill(
                        label:
                            '${topic.accuracy.round()}% · ${isCritical ? 'Weak' : 'Moderate'}',
                        tone: isCritical ? PillTone.error : PillTone.warning,
                        icon: isCritical
                            ? Icons.priority_high_rounded
                            : Icons.trending_down_rounded,
                      ),
                    ],
                  ),
                );
              }),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.accentPurple,
                  ),
                  onPressed: () => context.go('/practice/incorrect'),
                  icon: const Icon(Icons.track_changes_rounded, size: 18),
                  label: const Text('Practice Weak & Incorrect Topics'),
                ),
              ),
            ],
          ],
        ),
      ),
    );

    final validAttempts = attempts
        .where((a) => questionMap.containsKey(a.questionId))
        .take(10)
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Performance Analytics'),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 12),
            child: StatusPill(
              label: 'GATE CSE · Recorded Data',
              tone: PillTone.info,
            ),
          ),
        ],
      ),
      body: ResponsiveCenter(
        child: ListView(
          padding: ResponsiveLayout.pagePadding(context),
          children: [
            GridView(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: ResponsiveLayout.isMobile(context) ? 2 : 4,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                mainAxisExtent: 110,
              ),
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                _MetricCard(
                  label: 'OVERALL ACCURACY',
                  value: '${summary.overallAccuracy.round()}%',
                  subtext:
                      '${summary.correctCount} correct · ${summary.incorrectCount} wrong',
                  accentColor: _accuracyColor(summary.overallAccuracy),
                ),
                _MetricCard(
                  label: 'ATTEMPTED',
                  value: '${summary.attemptedCount} Qs',
                  subtext: 'of ${summary.extractedQuestionsCount} extracted',
                  accentColor: AppTheme.secondaryBlue,
                ),
                _MetricCard(
                  label: '1-MARK ACCURACY',
                  value: '${summary.oneMarkAccuracy.round()}%',
                  subtext: _tierName(summary.oneMarkAccuracy),
                  accentColor: _accuracyColor(summary.oneMarkAccuracy),
                ),
                _MetricCard(
                  label: '2-MARK ACCURACY',
                  value: '${summary.twoMarkAccuracy.round()}%',
                  subtext: _tierName(summary.twoMarkAccuracy),
                  accentColor: _accuracyColor(summary.twoMarkAccuracy),
                ),
              ],
            ),
            const SizedBox(height: 18),
            ResponsiveSplitRow(
              left: subjectAccuracyCard,
              right: revisionRecommendationsCard,
              leftFlex: 6,
              rightFlex: 5,
            ),
            const SizedBox(height: 22),
            SectionHeader(
              title: 'Attempt History',
              subtitle: 'Tap any attempt to review the question & explanation',
              actionLabel: 'View All',
              onAction: () => context.push('/performance/history'),
            ),
            const SizedBox(height: 10),
            if (validAttempts.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('No attempts recorded yet.'),
                ),
              )
            else
              LayoutBuilder(
                builder: (context, constraints) {
                  if (constraints.maxWidth < 760) {
                    return Column(
                      children: [
                        for (final attempt in validAttempts)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: _AttemptHistoryTile(
                              attempt: attempt,
                              question: questionMap[attempt.questionId]!,
                              onTap: () => context
                                  .push('/question/${attempt.questionId}'),
                            ),
                          ),
                      ],
                    );
                  }

                  final rows = <Widget>[];
                  for (var i = 0; i < validAttempts.length; i += 2) {
                    final first = validAttempts[i];
                    final second = i + 1 < validAttempts.length
                        ? validAttempts[i + 1]
                        : null;
                    rows.add(
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          children: [
                            Expanded(
                              child: _AttemptHistoryTile(
                                attempt: first,
                                question: questionMap[first.questionId]!,
                                onTap: () => context
                                    .push('/question/${first.questionId}'),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: second == null
                                  ? const SizedBox.shrink()
                                  : _AttemptHistoryTile(
                                      attempt: second,
                                      question: questionMap[second.questionId]!,
                                      onTap: () => context.push(
                                        '/question/${second.questionId}',
                                      ),
                                    ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }
                  return Column(children: rows);
                },
              ),
          ],
        ),
      ),
    );
  }

  static Color _accuracyColor(double accuracy) {
    if (accuracy >= 75) return AppTheme.successGreen;
    if (accuracy >= 55) return AppTheme.warningAmber;
    return AppTheme.destructiveRed;
  }

  static String _tierName(double accuracy) {
    if (accuracy >= 75) return 'Strong';
    if (accuracy >= 55) return 'Moderate';
    return 'Weak';
  }
}

/// Dedicated route `/performance/history` displaying full attempt history.
class AttemptHistoryScreen extends ConsumerWidget {
  const AttemptHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final attempts = ref.watch(attemptsProvider);
    final questions = ref.watch(questionsProvider);
    final questionMap = <String, Question>{for (final q in questions) q.id: q};
    final validAttempts =
        attempts.where((a) => questionMap.containsKey(a.questionId)).toList();

    return Scaffold(
      appBar: AppBar(title: Text('Attempt History (${validAttempts.length})')),
      body: ResponsiveCenter(
        child: validAttempts.isEmpty
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('No attempts recorded yet.'),
                ),
              )
            : ListView.separated(
                padding: ResponsiveLayout.pagePadding(context),
                itemCount: validAttempts.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final attempt = validAttempts[index];
                  return _AttemptHistoryTile(
                    attempt: attempt,
                    question: questionMap[attempt.questionId]!,
                    onTap: () =>
                        context.push('/question/${attempt.questionId}'),
                  );
                },
              ),
      ),
    );
  }
}

class _AttemptHistoryTile extends StatelessWidget {
  const _AttemptHistoryTile({
    required this.attempt,
    required this.question,
    required this.onTap,
  });

  final AttemptRecord attempt;
  final Question question;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final subject = GateTaxonomy.byId(question.subjectId);

    return Card(
      child: ListTile(
        onTap: onTap,
        title: Text(
          'Q.${question.questionNumber} · ${subject.shortName} (${question.topic})',
          style: textTheme.titleSmall,
        ),
        subtitle: Text(
          '${question.paperTitle} · ${question.marks}M · Selected: ${attempt.selectedAnswerDisplay}',
          style: textTheme.bodySmall,
        ),
        trailing: attempt.isCorrect == null
            ? const StatusPill(label: 'Unverified', tone: PillTone.warning)
            : StatusPill(
                label: attempt.isCorrect! ? 'Correct' : 'Incorrect',
                tone: attempt.isCorrect! ? PillTone.success : PillTone.error,
                icon: attempt.isCorrect!
                    ? Icons.check_rounded
                    : Icons.close_rounded,
              ),
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.subtext,
    required this.accentColor,
  });

  final String label;
  final String value;
  final String subtext;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: textTheme.labelSmall),
            Text(
              value,
              style: textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: accentColor,
              ),
            ),
            Text(
              subtext,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
