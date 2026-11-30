import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/constants/gate_taxonomy.dart';
import '../../../shared/models/uploaded_paper.dart';
import '../../../shared/widgets/responsive_layout.dart';
import '../../../shared/widgets/section_header.dart';
import '../../../shared/widgets/status_pill.dart';
import '../../analytics/data/analytics_provider.dart';
import '../../auth/data/auth_provider.dart';
import '../../papers/data/papers_provider.dart';
import '../../practice/data/questions_provider.dart';

/// Home Dashboard recreated with ui-ux-pro-max Swiss Minimalist Light design:
/// crisp white containers, `#BFDBFE` accented focus cards, `#7C3AED` study CTA,
/// and strict data-driven metrics computed from saved records.
class HomeDashboardScreen extends ConsumerWidget {
  const HomeDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).user;
    final summary = ref.watch(analyticsSummaryProvider);
    final papers = ref.watch(papersProvider);
    final questions = ref.watch(questionsProvider);
    final bookmarks = ref.watch(bookmarksProvider);

    final textTheme = Theme.of(context).textTheme;

    final continueQuestion = questions.isEmpty
        ? null
        : questions.firstWhere(
            (q) => !summary.latestAttemptByQuestion.containsKey(q.id),
            orElse: () => questions.first,
          );
    final continueSubject = continueQuestion == null
        ? null
        : GateTaxonomy.byId(continueQuestion.subjectId);

    final snapshotCard = Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.cardSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.subtleBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Preparation Snapshot',
                  style: textTheme.titleMedium,
                ),
              ),
              StatusPill(
                label: '${summary.uploadedPapersCount} Papers',
                tone: PillTone.neutral,
                icon: Icons.description_outlined,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Semantics(
                label: 'Overall accuracy ${summary.overallAccuracy.round()} percent',
                child: SizedBox(
                  width: 78,
                  height: 78,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      CircularProgressIndicator(
                        value: summary.overallAccuracy / 100,
                        strokeWidth: 7,
                        backgroundColor: AppTheme.mutedSurface,
                        color: summary.overallAccuracy >= 75
                            ? AppTheme.successGreen
                            : summary.overallAccuracy >= 55
                                ? AppTheme.warningAmber
                                : AppTheme.destructiveRed,
                      ),
                      Center(
                        child: Text(
                          '${summary.overallAccuracy.round()}%',
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Overall Accuracy', style: textTheme.labelMedium),
                    const SizedBox(height: 4),
                    Text(
                      '${summary.attemptedCount} / ${summary.extractedQuestionsCount} Qs Attempted',
                      style: textTheme.titleSmall,
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        StatusPill(
                          label: '${summary.correctCount} Correct',
                          tone: PillTone.success,
                          icon: Icons.check_circle_outline_rounded,
                        ),
                        StatusPill(
                          label: '${summary.incorrectCount} Incorrect',
                          tone: PillTone.error,
                          icon: Icons.cancel_outlined,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );

    final continueCard = Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.cardSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.accentBorder, width: 1.5),
      ),
      child: continueQuestion == null || continueSubject == null
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const StatusPill(
                  label: 'GET STARTED',
                  tone: PillTone.accent,
                  icon: Icons.upload_file_rounded,
                ),
                const SizedBox(height: 12),
                Text(
                  'Upload your first GATE PYQ paper',
                  style: textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  'Add a question paper PDF and optional official answer key to build your personal practice bank.',
                  style: textTheme.bodySmall,
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.accentPurple,
                    ),
                    onPressed: () => context.go('/papers'),
                    icon: const Icon(Icons.upload_file_rounded, size: 18),
                    label: const Text('Go to Papers'),
                  ),
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    StatusPill(
                      label: 'CONTINUE PRACTISING',
                      tone: PillTone.accent,
                      icon: Icons.play_arrow_rounded,
                    ),
                    StatusPill(
                      label: 'Next Unattempted',
                      tone: PillTone.info,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  '${continueSubject.name} · ${continueQuestion.topic}',
                  style: textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  'Q.${continueQuestion.questionNumber} (${continueQuestion.paperTitle}) · ${continueQuestion.marks} ${continueQuestion.marks == 1 ? 'Mark' : 'Marks'} · ${continueQuestion.questionType.name.toUpperCase()}',
                  style: textTheme.bodySmall,
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.accentPurple,
                    ),
                    onPressed: () =>
                        context.push('/question/${continueQuestion.id}'),
                    icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                    label: const Text('Resume Practice'),
                  ),
                ),
              ],
            ),
    );

    final weakTopicsSection = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: 'Weak Topics Needing Revision',
          subtitle: 'Calculated from your recorded attempts',
          actionLabel: 'Analytics',
          onAction: () => context.go('/performance'),
        ),
        const SizedBox(height: 10),
        if (summary.weakTopics.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'No weak topics flagged yet — attempt questions to build your accuracy profile.',
              ),
            ),
          )
        else
          ...summary.weakTopics.take(3).map((topic) {
            final isCritical = topic.accuracy < 55;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${topic.subjectName} — ${topic.topic}',
                              style: textTheme.titleSmall,
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                StatusPill(
                                  label:
                                      '${topic.accuracy.round()}% · ${isCritical ? 'Weak' : 'Moderate'}',
                                  tone: isCritical
                                      ? PillTone.error
                                      : PillTone.warning,
                                  icon: isCritical
                                      ? Icons.warning_amber_rounded
                                      : Icons.trending_down_rounded,
                                ),
                                Text(
                                  '${topic.correctCount}/${topic.attemptedCount} correct',
                                  style: textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton(
                        onPressed: () =>
                            context.go('/practice?subject=${topic.subjectId}'),
                        child: const Text('Practice'),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
      ],
    );

    final recentPapersSection = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: 'Recently Uploaded Papers',
          subtitle: 'Extraction and verification status',
          actionLabel: 'Manage All',
          onAction: () => context.go('/papers'),
        ),
        const SizedBox(height: 10),
        if (papers.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'No papers uploaded yet. Upload a GATE PDF from the Papers tab to get started.',
              ),
            ),
          )
        else
          ...papers.take(3).map((paper) {
          final (tone, icon) = _paperStatusStyle(paper.status);
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Card(
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                title: Text(
                  paper.displayTitle,
                  style: textTheme.titleSmall,
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      StatusPill(
                        label: paper.status.label,
                        tone: tone,
                        icon: icon,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        paper.statusMessage.isNotEmpty
                            ? paper.statusMessage
                            : '${paper.totalQuestions} questions extracted',
                        style: textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => context.push('/papers/${paper.id}'),
              ),
            ),
          );
        }),
      ],
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('GATE Prep'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: StatusPill(
              label: user?.targetBranch ?? 'GATE CSE',
              tone: PillTone.info,
              icon: Icons.school_outlined,
            ),
          ),
          IconButton(
            tooltip: 'Search questions',
            icon: const Icon(Icons.search_rounded),
            onPressed: () => context.go('/practice'),
          ),
        ],
      ),
      body: ResponsiveCenter(
        child: ListView(
          padding: ResponsiveLayout.pagePadding(context),
          children: [
            Text(
              'Welcome back, ${user?.displayName.split(' ').first ?? 'Aspirant'}',
              style: textTheme.headlineSmall,
            ),
            const SizedBox(height: 4),
            Text(
              'Metrics below are calculated directly from your saved papers and recorded attempts.',
              style: textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            ResponsiveSplitRow(
              left: snapshotCard,
              right: continueCard,
              leftFlex: 6,
              rightFlex: 5,
            ),
            const SizedBox(height: 22),
            SectionHeader(
              title: 'Quick Practice Shortcuts',
              actionLabel: 'All Filters',
              onAction: () => context.go('/practice'),
            ),
            const SizedBox(height: 10),
            GridView(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: ResponsiveLayout.isMobile(context) ? 2 : 4,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                mainAxisExtent: 76,
              ),
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                _QuickShortcutTile(
                  icon: Icons.shuffle_rounded,
                  title: 'Mixed Practice',
                  subtitle: '${questions.length} Qs ready',
                  onTap: () => context.go('/practice'),
                ),
                _QuickShortcutTile(
                  icon: Icons.bookmark_rounded,
                  title: 'Bookmarked',
                  subtitle: '${bookmarks.length} saved',
                  onTap: () => context.go('/practice?filter=bookmarked'),
                ),
                _QuickShortcutTile(
                  icon: Icons.close_rounded,
                  title: 'Incorrect Qs',
                  subtitle: '${summary.incorrectCount} to revise',
                  onTap: () => context.go('/practice?filter=incorrect'),
                ),
                _QuickShortcutTile(
                  icon: Icons.upload_file_rounded,
                  title: 'Upload Paper',
                  subtitle: 'PDF + Key',
                  onTap: () => context.go('/papers'),
                ),
              ],
            ),
            const SizedBox(height: 24),
            ResponsiveSplitRow(
              left: weakTopicsSection,
              right: recentPapersSection,
            ),
          ],
        ),
      ),
    );
  }

  (PillTone, IconData) _paperStatusStyle(PaperProcessingStatus status) {
    switch (status) {
      case PaperProcessingStatus.completed:
        return (PillTone.success, Icons.check_circle_outline_rounded);
      case PaperProcessingStatus.needsReview:
        return (PillTone.warning, Icons.rate_review_outlined);
      case PaperProcessingStatus.failed:
        return (PillTone.error, Icons.error_outline_rounded);
      default:
        return (PillTone.info, Icons.sync_rounded);
    }
  }
}

class _QuickShortcutTile extends StatelessWidget {
  const _QuickShortcutTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppTheme.mutedSurface,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 18, color: AppTheme.primaryBlue),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.labelLarge,
                    ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
