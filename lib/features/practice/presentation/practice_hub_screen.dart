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
import '../../analytics/data/analytics_provider.dart';
import '../data/questions_provider.dart';

class PracticeHubScreen extends ConsumerStatefulWidget {
  const PracticeHubScreen({
    super.key,
    this.initialSubjectId,
    this.initialFilter,
  });

  final String? initialSubjectId;
  final String? initialFilter;

  @override
  ConsumerState<PracticeHubScreen> createState() => _PracticeHubScreenState();
}

class _PracticeHubScreenState extends ConsumerState<PracticeHubScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  String? _selectedSubjectId;
  int? _selectedMarks; // 1 or 2
  QuestionType? _selectedType;
  String _statusFilter = 'all';

  @override
  void initState() {
    super.initState();
    _selectedSubjectId = widget.initialSubjectId;
    if (widget.initialFilter != null) {
      _statusFilter = widget.initialFilter!;
    }
  }

  @override
  void didUpdateWidget(covariant PracticeHubScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialSubjectId != oldWidget.initialSubjectId &&
        widget.initialSubjectId != null) {
      setState(() => _selectedSubjectId = widget.initialSubjectId);
    }
    if (widget.initialFilter != oldWidget.initialFilter &&
        widget.initialFilter != null) {
      setState(() => _statusFilter = widget.initialFilter!);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _clearFilters() {
    setState(() {
      _searchController.clear();
      _searchQuery = '';
      _selectedSubjectId = null;
      _selectedMarks = null;
      _statusFilter = 'all';
      _selectedType = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final questions = ref.watch(questionsProvider);
    final bookmarks = ref.watch(bookmarksProvider);
    final markedForReview = ref.watch(markedForReviewProvider);
    final summary = ref.watch(analyticsSummaryProvider);

    final textTheme = Theme.of(context).textTheme;
    final isMobile = ResponsiveLayout.isMobile(context);

    final filteredQuestions = questions.where((q) {
      if (_selectedSubjectId != null && q.subjectId != _selectedSubjectId) {
        return false;
      }
      if (_selectedMarks != null && q.marks != _selectedMarks) {
        return false;
      }
      if (_selectedType != null && q.questionType != _selectedType) {
        return false;
      }
      final attempt = summary.latestAttemptByQuestion[q.id];
      switch (_statusFilter) {
        case 'unattempted':
          if (attempt != null) return false;
          break;
        case 'incorrect':
          if (attempt?.isCorrect != false) return false;
          break;
        case 'bookmarked':
          if (!bookmarks.contains(q.id)) return false;
          break;
        case 'review':
          if (!markedForReview.contains(q.id)) return false;
          break;
      }

      if (_searchQuery.isNotEmpty) {
        final query = _searchQuery.toLowerCase();
        final subjectName = GateTaxonomy.byId(q.subjectId).name.toLowerCase();
        final matches = q.questionText.toLowerCase().contains(query) ||
            subjectName.contains(query) ||
            q.topic.toLowerCase().contains(query) ||
            q.subtopic.toLowerCase().contains(query) ||
            q.year.toString().contains(query) ||
            'q.${q.questionNumber}'.contains(query) ||
            q.questionNumber.toString() == query;
        if (!matches) return false;
      }
      return true;
    }).toList();

    final hasActiveFilter = _searchQuery.isNotEmpty ||
        _selectedSubjectId != null ||
        _selectedMarks != null ||
        _selectedType != null ||
        _statusFilter != 'all';

    final filterChips = <Widget>[
      FilterChip(
        label: const Text('1 Mark'),
        selected: _selectedMarks == 1,
        onSelected: (selected) =>
            setState(() => _selectedMarks = selected ? 1 : null),
      ),
      FilterChip(
        label: const Text('2 Marks'),
        selected: _selectedMarks == 2,
        onSelected: (selected) =>
            setState(() => _selectedMarks = selected ? 2 : null),
      ),
      for (final type in QuestionType.values)
        FilterChip(
          label: Text(type.label),
          selected: _selectedType == type,
          onSelected: (selected) =>
              setState(() => _selectedType = selected ? type : null),
        ),
      FilterChip(
        label: const Text('Unattempted'),
        selected: _statusFilter == 'unattempted',
        onSelected: (selected) => setState(
          () => _statusFilter = selected ? 'unattempted' : 'all',
        ),
      ),
      FilterChip(
        label: Text('Bookmarked (${bookmarks.length})'),
        selected: _statusFilter == 'bookmarked',
        onSelected: (selected) => setState(
          () => _statusFilter = selected ? 'bookmarked' : 'all',
        ),
      ),
      FilterChip(
        label: Text('Incorrect (${summary.incorrectCount})'),
        selected: _statusFilter == 'incorrect',
        onSelected: (selected) => setState(
          () => _statusFilter = selected ? 'incorrect' : 'all',
        ),
      ),
      FilterChip(
        label: Text('Marked for Review (${markedForReview.length})'),
        selected: _statusFilter == 'review',
        onSelected: (selected) => setState(
          () => _statusFilter = selected ? 'review' : 'all',
        ),
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Practice Bank'),
        actions: [
          if (hasActiveFilter)
            TextButton(
              onPressed: _clearFilters,
              child: const Text('Clear Filters'),
            ),
        ],
      ),
      body: ResponsiveCenter(
        child: ListView(
          padding: ResponsiveLayout.pagePadding(context),
          children: [
            TextField(
              controller: _searchController,
              onChanged: (value) => setState(() => _searchQuery = value.trim()),
              decoration: InputDecoration(
                hintText: 'Search question text, subject, topic, year, Q#...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        tooltip: 'Clear search',
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
              ),
            ),
            const SizedBox(height: 12),
            if (isMobile)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (var i = 0; i < filterChips.length; i++) ...[
                      if (i > 0) const SizedBox(width: 8),
                      filterChips[i],
                    ],
                  ],
                ),
              )
            else
              Wrap(spacing: 8, runSpacing: 8, children: filterChips),
            const SizedBox(height: 18),
            if (!hasActiveFilter) ...[
              const SectionHeader(
                title: 'Practice Modes',
                subtitle: 'Choose a focused revision deck',
              ),
              const SizedBox(height: 10),
              GridView(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: isMobile ? 2 : 4,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  mainAxisExtent: 74,
                ),
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _ModeCard(
                    icon: Icons.play_circle_outline_rounded,
                    iconColor: AppTheme.accentPurple,
                    title: 'Mixed Practice',
                    countLabel: '${questions.length} Qs',
                    onTap: () {
                      if (questions.isNotEmpty) {
                        context.push('/question/${questions.first.id}');
                      }
                    },
                  ),
                  _ModeCard(
                    icon: Icons.bookmark_border_rounded,
                    iconColor: AppTheme.primaryBlue,
                    title: 'Bookmarked',
                    countLabel: '${bookmarks.length} Qs',
                    onTap: () => setState(() => _statusFilter = 'bookmarked'),
                  ),
                  _ModeCard(
                    icon: Icons.error_outline_rounded,
                    iconColor: AppTheme.destructiveRed,
                    title: 'Incorrect Qs',
                    countLabel: '${summary.incorrectCount} Qs',
                    onTap: () => setState(() => _statusFilter = 'incorrect'),
                  ),
                  _ModeCard(
                    icon: Icons.flag_outlined,
                    iconColor: AppTheme.warningAmber,
                    title: 'Needs Review',
                    countLabel: '${markedForReview.length} Qs',
                    onTap: () => setState(() => _statusFilter = 'review'),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              const SectionHeader(
                title: 'GATE CSE Subjects',
                subtitle: 'Tap a subject to filter questions',
              ),
              const SizedBox(height: 10),
              if (isMobile)
                SizedBox(
                  height: 88,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: GateTaxonomy.cseSubjects.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 10),
                    itemBuilder: (context, index) {
                      final subject = GateTaxonomy.cseSubjects[index];
                      final count = questions
                          .where((q) => q.subjectId == subject.id)
                          .length;
                      return SizedBox(
                        width: 158,
                        child: _SubjectTile(
                          subject: subject,
                          questionCount: count,
                          onTap: () =>
                              setState(() => _selectedSubjectId = subject.id),
                        ),
                      );
                    },
                  ),
                )
              else
                LayoutBuilder(
                  builder: (context, constraints) {
                    final cols = constraints.maxWidth >= 900 ? 4 : 3;
                    return GridView.builder(
                      itemCount: GateTaxonomy.cseSubjects.length,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: cols,
                        mainAxisSpacing: 10,
                        crossAxisSpacing: 10,
                        mainAxisExtent: 82,
                      ),
                      itemBuilder: (context, index) {
                        final subject = GateTaxonomy.cseSubjects[index];
                        final count = questions
                            .where((q) => q.subjectId == subject.id)
                            .length;
                        return _SubjectTile(
                          subject: subject,
                          questionCount: count,
                          onTap: () =>
                              setState(() => _selectedSubjectId = subject.id),
                        );
                      },
                    );
                  },
                ),
              const SizedBox(height: 22),
            ] else if (_selectedSubjectId != null) ...[
              Wrap(
                spacing: 8,
                children: [
                  InputChip(
                    label: Text(
                      'Subject: ${GateTaxonomy.byId(_selectedSubjectId!).name}',
                    ),
                    onDeleted: () => setState(() => _selectedSubjectId = null),
                  ),
                ],
              ),
              const SizedBox(height: 12),
            ],
            SectionHeader(
              title: 'Questions (${filteredQuestions.length})',
              subtitle: hasActiveFilter
                  ? 'Filtered results'
                  : 'Tap any question to practice',
            ),
            const SizedBox(height: 10),
            if (filteredQuestions.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.search_off_rounded,
                        size: 38,
                        color: AppTheme.inkMuted,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'No questions match your filters',
                        style: textTheme.titleSmall,
                      ),
                      const SizedBox(height: 6),
                      TextButton(
                        onPressed: _clearFilters,
                        child: const Text('Reset All Filters'),
                      ),
                    ],
                  ),
                ),
              )
            else
              LayoutBuilder(
                builder: (context, constraints) {
                  if (constraints.maxWidth < 760) {
                    return Column(
                      children: [
                        for (final q in filteredQuestions)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _QuestionSummaryCard(
                              question: q,
                              attempt: summary.latestAttemptByQuestion[q.id],
                              isBookmarked: bookmarks.contains(q.id),
                              isMarked: markedForReview.contains(q.id),
                              onTap: () => context.push('/question/${q.id}'),
                            ),
                          ),
                      ],
                    );
                  }

                  final rows = <Widget>[];
                  for (var i = 0; i < filteredQuestions.length; i += 2) {
                    final first = filteredQuestions[i];
                    final second = i + 1 < filteredQuestions.length
                        ? filteredQuestions[i + 1]
                        : null;
                    rows.add(
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(
                                child: _QuestionSummaryCard(
                                  question: first,
                                  stretchHeight: true,
                                  attempt:
                                      summary.latestAttemptByQuestion[first.id],
                                  isBookmarked: bookmarks.contains(first.id),
                                  isMarked: markedForReview.contains(first.id),
                                  onTap: () =>
                                      context.push('/question/${first.id}'),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: second == null
                                    ? const SizedBox.shrink()
                                    : _QuestionSummaryCard(
                                        question: second,
                                        stretchHeight: true,
                                        attempt: summary
                                            .latestAttemptByQuestion[second.id],
                                        isBookmarked:
                                            bookmarks.contains(second.id),
                                        isMarked:
                                            markedForReview.contains(second.id),
                                        onTap: () => context
                                            .push('/question/${second.id}'),
                                      ),
                              ),
                            ],
                          ),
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
}

class _SubjectTile extends StatelessWidget {
  const _SubjectTile({
    required this.subject,
    required this.questionCount,
    required this.onTap,
  });

  final GateSubject subject;
  final int questionCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Icon(subject.icon, size: 18, color: AppTheme.primaryBlue),
                  Text(
                    '$questionCount Qs',
                    style: textTheme.labelSmall,
                  ),
                ],
              ),
              Text(
                subject.shortName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.titleSmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuestionSummaryCard extends StatelessWidget {
  const _QuestionSummaryCard({
    required this.question,
    required this.attempt,
    required this.isBookmarked,
    required this.isMarked,
    required this.onTap,
    this.stretchHeight = false,
  });

  final Question question;
  final AttemptRecord? attempt;
  final bool isBookmarked;
  final bool isMarked;
  final VoidCallback onTap;
  final bool stretchHeight;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final subject = GateTaxonomy.byId(question.subjectId);

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: stretchHeight ? MainAxisSize.max : MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        StatusPill(
                          label:
                              '${question.paperTitle} · Q.${question.questionNumber}',
                          tone: PillTone.neutral,
                        ),
                        StatusPill(
                          label:
                              '${question.marks}M · ${question.questionType.label}',
                          tone: PillTone.info,
                        ),
                      ],
                    ),
                  ),
                  if (isBookmarked)
                    const Icon(
                      Icons.bookmark_rounded,
                      size: 18,
                      color: AppTheme.primaryBlue,
                    ),
                  if (isMarked) ...[
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.flag_rounded,
                      size: 18,
                      color: AppTheme.warningAmber,
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 8),
              Text(
                '${subject.name} · ${question.topic}',
                style: textTheme.labelMedium?.copyWith(
                  color: AppTheme.primaryBlue,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                question.questionText,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodyMedium,
              ),
              if (stretchHeight) const Spacer(),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (attempt != null && attempt!.isCorrect != null)
                    Flexible(
                      child: StatusPill(
                        label: attempt!.isCorrect!
                            ? 'Attempted · Correct'
                            : 'Attempted · Incorrect',
                        tone: attempt!.isCorrect!
                            ? PillTone.success
                            : PillTone.error,
                        icon: attempt!.isCorrect!
                            ? Icons.check_circle_outline_rounded
                            : Icons.cancel_outlined,
                      ),
                    )
                  else
                    const Flexible(
                      child: StatusPill(
                        label: 'Unattempted',
                        tone: PillTone.neutral,
                      ),
                    ),
                  const SizedBox(width: 8),
                  Text(
                    'Solve →',
                    style: textTheme.labelLarge?.copyWith(
                      color: AppTheme.primaryBlue,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ModeCard extends StatelessWidget {
  const _ModeCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.countLabel,
    required this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String countLabel;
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
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AppTheme.mutedSurface,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: iconColor, size: 19),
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
                    Text(countLabel, style: textTheme.bodySmall),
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
