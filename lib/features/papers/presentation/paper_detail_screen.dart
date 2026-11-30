import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/constants/gate_taxonomy.dart';
import '../../../shared/models/question.dart';
import '../../../shared/models/uploaded_paper.dart';
import '../../../shared/widgets/responsive_layout.dart';
import '../../../shared/widgets/status_pill.dart';
import '../../practice/data/questions_provider.dart';
import '../data/papers_provider.dart';

/// Displays paper metadata, processing state, and extracted questions with
/// manual classification & answer-verification review (PRD Sections 4.5, 4.6, 9).
class PaperDetailScreen extends ConsumerWidget {
  const PaperDetailScreen({
    super.key,
    required this.paperId,
  });

  final String paperId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final papers = ref.watch(papersProvider);
    final paperIndex = papers.indexWhere((p) => p.id == paperId);
    if (paperIndex == -1) {
      return Scaffold(
        appBar: AppBar(title: const Text('Paper Details')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text('Paper not found or still loading from Appwrite.'),
          ),
        ),
      );
    }
    final paper = papers[paperIndex];
    final paperQuestions = ref
        .watch(questionsProvider)
        .where((q) => q.paperId == paper.id)
        .toList();

    final textTheme = Theme.of(context).textTheme;

    final metadataCard = Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                StatusPill(
                  label: paper.status.label,
                  tone: paper.status == PaperProcessingStatus.completed
                      ? PillTone.success
                      : paper.status == PaperProcessingStatus.needsReview
                          ? PillTone.warning
                          : paper.status == PaperProcessingStatus.failed
                              ? PillTone.error
                              : PillTone.info,
                ),
                StatusPill(label: paper.branch, tone: PillTone.neutral),
                StatusPill(label: '${paper.year}', tone: PillTone.neutral),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Question PDF: ${paper.questionPdfName}',
              style: textTheme.titleSmall,
            ),
            const SizedBox(height: 4),
            Text(
              'Answer Key PDF: ${paper.answerKeyPdfName ?? 'Not supplied'}',
              style: textTheme.bodySmall,
            ),
            if (paper.statusMessage.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                paper.errorMessage ?? paper.statusMessage,
                style: textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
    );

    final questionsSection = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Extracted Questions (${paperQuestions.length})',
          style: textTheme.titleMedium,
        ),
        const SizedBox(height: 10),
        if (paperQuestions.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Text(
                    paper.status == PaperProcessingStatus.failed
                        ? 'Extraction failed before questions were saved.'
                        : 'No questions indexed for this paper yet.',
                    style: textTheme.bodyMedium,
                  ),
                  if (paper.status == PaperProcessingStatus.failed) ...[
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () =>
                          ref.read(papersProvider.notifier).retryJob(paper.id),
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Retry Processing Job'),
                    ),
                  ],
                ],
              ),
            ),
          )
        else
          ...paperQuestions.map((q) {
            final subject = GateTaxonomy.byId(q.subjectId);
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          StatusPill(
                            label: 'Q.${q.questionNumber} · p.${q.sourcePage}',
                            tone: PillTone.neutral,
                          ),
                          const SizedBox(width: 6),
                          StatusPill(
                            label: '${q.marks}M · ${q.questionType.label}',
                            tone: PillTone.info,
                          ),
                          const Spacer(),
                          if (q.needsClassificationReview)
                            const StatusPill(
                              label: 'Review',
                              tone: PillTone.warning,
                              icon: Icons.flag_outlined,
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${subject.name} · ${q.topic} (${q.subtopic})',
                        style: textTheme.labelMedium?.copyWith(
                          color: AppTheme.primaryBlue,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        q.questionText,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          StatusPill(
                            label: q.verificationStatus.badgeLabel,
                            tone: q.verificationStatus.isVerified
                                ? PillTone.success
                                : PillTone.warning,
                          ),
                          TextButton(
                            onPressed: () =>
                                _openEditReviewSheet(context, ref, q),
                            child: const Text('Fix Tags'),
                          ),
                          FilledButton(
                            onPressed: () => context.push('/question/${q.id}'),
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(48, 38),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                              ),
                            ),
                            child: const Text('Attempt'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
      ],
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(paper.displayTitle),
        actions: [
          if (paper.status == PaperProcessingStatus.needsReview)
            TextButton.icon(
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(context);
                try {
                  await ref
                      .read(papersProvider.notifier)
                      .markPaperReviewed(paper.id);
                  messenger.showSnackBar(
                    const SnackBar(content: Text('Paper marked as reviewed')),
                  );
                } catch (e) {
                  messenger.showSnackBar(
                    SnackBar(content: Text(e.toString())),
                  );
                }
              },
              icon: const Icon(Icons.check_rounded, size: 18),
              label: const Text('Mark Done'),
            ),
        ],
      ),
      body: ResponsiveCenter(
        child: ListView(
          padding: ResponsiveLayout.pagePadding(context),
          children: [
            ResponsiveSplitRow(
              left: metadataCard,
              right: questionsSection,
              leftFlex: 4,
              rightFlex: 7,
            ),
          ],
        ),
      ),
    );
  }

  void _openEditReviewSheet(
    BuildContext context,
    WidgetRef ref,
    Question question,
  ) {
    var selectedSubjectId = question.subjectId;
    var selectedTopic = question.topic;
    var selectedSubtopic = question.subtopic;
    var selectedMarks = question.marks;
    var selectedType = question.questionType;
    var selectedVerification = question.verificationStatus;

    ResponsiveLayout.showAdaptiveSheetOrDialog<void>(
      context: context,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final subject = GateTaxonomy.byId(selectedSubjectId);
            final topicKeys = subject.topics.keys.toList();
            if (!topicKeys.contains(selectedTopic)) {
              selectedTopic = topicKeys.first;
            }
            final subtopics = subject.topics[selectedTopic] ?? ['General'];
            if (!subtopics.contains(selectedSubtopic)) {
              selectedSubtopic = subtopics.first;
            }

            return Padding(
              padding: EdgeInsets.fromLTRB(
                24,
                16,
                24,
                MediaQuery.viewInsetsOf(context).bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Review & Correct Q.${question.questionNumber}',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      initialValue: selectedSubjectId,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Subject'),
                      items: GateTaxonomy.cseSubjects
                          .map(
                            (s) => DropdownMenuItem(
                              value: s.id,
                              child: Text(
                                s.name,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setModalState(() => selectedSubjectId = val);
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: selectedTopic,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Topic'),
                      items: topicKeys
                          .map(
                            (t) => DropdownMenuItem(
                              value: t,
                              child: Text(t, overflow: TextOverflow.ellipsis),
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setModalState(() => selectedTopic = val);
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: selectedSubtopic,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Subtopic'),
                      items: subtopics
                          .map(
                            (st) => DropdownMenuItem(
                              value: st,
                              child: Text(st, overflow: TextOverflow.ellipsis),
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setModalState(() => selectedSubtopic = val);
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<int>(
                            initialValue: selectedMarks,
                            isExpanded: true,
                            decoration: const InputDecoration(labelText: 'Marks'),
                            items: const [
                              DropdownMenuItem(value: 1, child: Text('1 Mark')),
                              DropdownMenuItem(value: 2, child: Text('2 Marks')),
                            ],
                            onChanged: (val) {
                              if (val != null) {
                                setModalState(() => selectedMarks = val);
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: DropdownButtonFormField<QuestionType>(
                            initialValue: selectedType,
                            isExpanded: true,
                            decoration: const InputDecoration(labelText: 'Type'),
                            items: QuestionType.values
                                .map(
                                  (t) => DropdownMenuItem(
                                    value: t,
                                    child: Text(t.label),
                                  ),
                                )
                                .toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setModalState(() => selectedType = val);
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<VerificationStatus>(
                      initialValue: selectedVerification,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Answer Verification Status',
                      ),
                      items: VerificationStatus.values
                          .map(
                            (v) => DropdownMenuItem(
                              value: v,
                              child: Text(
                                v.badgeLabel,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setModalState(() => selectedVerification = val);
                        }
                      },
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () async {
                        final messenger = ScaffoldMessenger.of(context);
                        final navigator = Navigator.of(sheetContext);
                        try {
                          await ref
                              .read(questionsProvider.notifier)
                              .updateQuestionReview(
                                questionId: question.id,
                                subjectId: selectedSubjectId,
                                topic: selectedTopic,
                                subtopic: selectedSubtopic,
                                marks: selectedMarks,
                                questionType: selectedType,
                                verificationStatus: selectedVerification,
                              );
                          navigator.pop();
                          messenger.showSnackBar(
                            const SnackBar(
                              content: Text('Question classification updated'),
                            ),
                          );
                        } catch (e) {
                          messenger.showSnackBar(
                            SnackBar(content: Text(e.toString())),
                          );
                        }
                      },
                      child: const Text('Save Corrections'),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
