import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/constants/gate_taxonomy.dart';
import '../../../shared/models/attempt_record.dart';
import '../../../shared/models/question.dart';
import '../../../shared/widgets/responsive_layout.dart';
import '../../../shared/widgets/status_pill.dart';
import '../../analytics/data/analytics_provider.dart';
import '../../auth/data/auth_provider.dart';
import '../data/questions_provider.dart';

/// Light-only Swiss Minimalist Question Attempt & Groq AI Explanation screen
/// with single-column mobile layout and CBT split-pane desktop workspace.
class QuestionAttemptScreen extends ConsumerStatefulWidget {
  const QuestionAttemptScreen({
    super.key,
    required this.questionId,
  });

  final String questionId;

  @override
  ConsumerState<QuestionAttemptScreen> createState() =>
      _QuestionAttemptScreenState();
}

class _QuestionAttemptScreenState extends ConsumerState<QuestionAttemptScreen> {
  final _natController = TextEditingController();
  Set<String> _selectedOptions = {};
  bool _hasSubmitted = false;
  bool? _evaluationResult;
  bool _showExplanation = false;
  bool _isFetchingGroq = false;
  bool _isSavingGroq = false;
  QuestionExplanation? _transientExplanation;
  String? _groqError;

  @override
  void didUpdateWidget(covariant QuestionAttemptScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.questionId != widget.questionId) {
      _resetLocalSelection();
    }
  }

  void _resetLocalSelection() {
    _natController.clear();
    _selectedOptions = {};
    _hasSubmitted = false;
    _evaluationResult = null;
    _showExplanation = false;
    _isFetchingGroq = false;
    _isSavingGroq = false;
    _transientExplanation = null;
    _groqError = null;
  }

  @override
  void dispose() {
    _natController.dispose();
    super.dispose();
  }

  void _handleOptionTap(Question question, String optionId) {
    if (_hasSubmitted) return;
    setState(() {
      if (question.questionType == QuestionType.mcq) {
        _selectedOptions = {optionId};
      } else {
        if (_selectedOptions.contains(optionId)) {
          _selectedOptions = {..._selectedOptions}..remove(optionId);
        } else {
          _selectedOptions = {..._selectedOptions, optionId};
        }
      }
    });
  }

  void _submitAnswer(Question question) {
    double? natValue;
    String answerDisplay;

    if (question.questionType == QuestionType.nat) {
      final raw = _natController.text.trim();
      natValue = double.tryParse(raw);
      if (natValue == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content:
                Text('Please enter a valid numeric value (integer or decimal).'),
          ),
        );
        return;
      }
      answerDisplay = raw;
    } else {
      if (_selectedOptions.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select an answer option first.')),
        );
        return;
      }
      final sorted = _selectedOptions.toList()..sort();
      answerDisplay = sorted.join(', ');
    }

    final result = question.evaluateSubmission(
      selectedOptionIds: _selectedOptions.toList(),
      enteredNatValue: natValue,
    );

    final autoExpand = ref.read(authProvider).user?.autoExpandExplanation ?? true;

    setState(() {
      _hasSubmitted = true;
      _evaluationResult = result;
      _showExplanation = autoExpand;
    });

    if (autoExpand && question.explanation == null && _transientExplanation == null) {
      _fetchExplanation(question.id);
    }

    ref
        .read(attemptsProvider.notifier)
        .recordAttempt(
          questionId: question.id,
          selectedAnswerDisplay: answerDisplay,
          isCorrect: result,
        )
        .catchError((Object e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save attempt: $e')),
        );
      }
    });
  }

  Future<void> _fetchExplanation(
    String questionId, {
    bool forceRegenerate = false,
  }) async {
    setState(() {
      _isFetchingGroq = true;
      _groqError = null;
    });
    try {
      final fetched = await ref
          .read(questionsProvider.notifier)
          .fetchGroqExplanation(questionId, forceRegenerate: forceRegenerate);
      if (mounted) {
        setState(() {
          _transientExplanation = fetched;
          _isFetchingGroq = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isFetchingGroq = false;
          _groqError = e.toString();
        });
      }
    }
  }

  Future<void> _saveExplanation(
    String questionId,
    QuestionExplanation explanation,
  ) async {
    setState(() => _isSavingGroq = true);
    try {
      final saved = await ref
          .read(questionsProvider.notifier)
          .saveGroqExplanation(
            questionId: questionId,
            explanation: explanation,
          );
      if (mounted) {
        setState(() {
          _transientExplanation = saved;
          _isSavingGroq = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Groq explanation saved to Appwrite')),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSavingGroq = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save explanation: $e')),
        );
      }
    }
  }

  void _navigateToQuestion(String targetId) {
    _resetLocalSelection();
    context.pushReplacement('/question/$targetId');
  }

  @override
  Widget build(BuildContext context) {
    final questions = ref.watch(questionsProvider);
    if (questions.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Practice Question')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.quiz_outlined,
                  size: 44,
                  color: AppTheme.inkMuted,
                ),
                const SizedBox(height: 12),
                Text(
                  'No questions available yet',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 6),
                Text(
                  'Upload and process a GATE PYQ paper first to start practising.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () => context.go('/papers'),
                  child: const Text('Go to Papers'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final bookmarks = ref.watch(bookmarksProvider);
    final markedForReview = ref.watch(markedForReviewProvider);
    final summary = ref.watch(analyticsSummaryProvider);

    final currentIndex = questions.indexWhere((q) => q.id == widget.questionId);
    final safeIndex = currentIndex == -1 ? 0 : currentIndex;
    final question = questions[safeIndex];
    final subject = GateTaxonomy.byId(question.subjectId);

    final isBookmarked = bookmarks.contains(question.id);
    final isMarked = markedForReview.contains(question.id);
    final textTheme = Theme.of(context).textTheme;
    final isWideWorkspace = MediaQuery.sizeOf(context).width >= 960;

    final questionStemAndInput = <Widget>[
      Wrap(
        spacing: 8,
        runSpacing: 6,
        children: [
          StatusPill(label: question.paperTitle, tone: PillTone.neutral),
          StatusPill(
            label: '${subject.shortName} · ${question.topic}',
            tone: PillTone.info,
          ),
          StatusPill(
            label:
                '${question.marks} ${question.marks == 1 ? 'Mark' : 'Marks'} · ${question.questionType.fullLabel}',
            tone: PillTone.neutral,
          ),
        ],
      ),
      const SizedBox(height: 12),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(question.questionText, style: textTheme.bodyLarge),
              if (question.codeOrTableSnippet != null) ...[
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppTheme.mutedSurface,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppTheme.subtleBorder),
                  ),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Text(
                      question.codeOrTableSnippet!,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12.5,
                        height: 1.5,
                        color: AppTheme.inkPrimary,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      const SizedBox(height: 14),
      if (question.questionType == QuestionType.nat)
        _NatInputCard(
          controller: _natController,
          enabled: !_hasSubmitted,
          hasSubmitted: _hasSubmitted,
          isCorrect: _evaluationResult,
        )
      else
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (question.questionType == QuestionType.msq)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  'Multiple Select Question (MSQ): select all correct options.',
                  style: textTheme.labelMedium,
                ),
              ),
            ...question.options.map((option) {
              final isSelected = _selectedOptions.contains(option.id);
              final isCorrectOption =
                  question.correctOptionIds.contains(option.id);

              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _OptionTile(
                  option: option,
                  isMultiSelect: question.questionType == QuestionType.msq,
                  isSelected: isSelected,
                  hasSubmitted: _hasSubmitted,
                  showAnswerStatus: _hasSubmitted &&
                      question.verificationStatus !=
                          VerificationStatus.unmatched,
                  isCorrectOption: isCorrectOption,
                  onTap: () => _handleOptionTap(question, option.id),
                ),
              );
            }),
          ],
        ),
      const SizedBox(height: 10),
      if (!_hasSubmitted)
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: () => _submitAnswer(question),
            icon: const Icon(Icons.check_circle_outline_rounded, size: 18),
            label: const Text('Submit Answer'),
          ),
        ),
    ];

    final activeExplanation = _transientExplanation ?? question.explanation;

    final feedbackAndExplanation = <Widget>[
      if (_hasSubmitted) ...[
        _ResultFeedbackBanner(
          question: question,
          evaluationResult: _evaluationResult,
          showExplanation: _showExplanation,
          onToggleExplanation: () {
            final next = !_showExplanation;
            setState(() => _showExplanation = next);
            if (next && activeExplanation == null && !_isFetchingGroq) {
              _fetchExplanation(question.id);
            }
          },
        ),
        if (_showExplanation) ...[
          const SizedBox(height: 12),
          _GroqExplanationCard(
            explanation: activeExplanation,
            isFetching: _isFetchingGroq,
            isSaving: _isSavingGroq,
            errorMessage: _groqError,
            onFetchOrRetry: () =>
                _fetchExplanation(question.id, forceRegenerate: activeExplanation != null),
            onSave: activeExplanation == null || activeExplanation.isSaved
                ? null
                : () => _saveExplanation(question.id, activeExplanation),
          ),
        ],
      ] else if (isWideWorkspace)
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.cardSurface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppTheme.accentBorder),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppTheme.accentPurpleBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.bolt_rounded,
                  color: AppTheme.accentPurple,
                  size: 19,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Submit your answer to evaluate against the verified key and unlock the step-by-step Groq AI explanation & memory tip.',
                  style: textTheme.bodySmall,
                ),
              ),
            ],
          ),
        ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Q.${question.questionNumber} · ${safeIndex + 1}/${questions.length}',
        ),
        actions: [
          IconButton(
            tooltip: isBookmarked ? 'Remove bookmark' : 'Bookmark question',
            icon: Icon(
              isBookmarked
                  ? Icons.bookmark_rounded
                  : Icons.bookmark_border_rounded,
              color: isBookmarked ? AppTheme.primaryBlue : AppTheme.inkMuted,
            ),
            onPressed: () =>
                ref.read(bookmarksProvider.notifier).toggle(question.id),
          ),
          IconButton(
            tooltip: isMarked ? 'Unmark for review' : 'Mark for review',
            icon: Icon(
              isMarked ? Icons.flag_rounded : Icons.flag_outlined,
              color: isMarked ? AppTheme.warningAmber : AppTheme.inkMuted,
            ),
            onPressed: () =>
                ref.read(markedForReviewProvider.notifier).toggle(question.id),
          ),
        ],
      ),
      body: Column(
        children: [
          LinearProgressIndicator(
            value: (safeIndex + 1) / questions.length,
            minHeight: 3,
            backgroundColor: AppTheme.mutedSurface,
            color: AppTheme.secondaryBlue,
          ),
          Expanded(
            child: ResponsiveCenter(
              maxWidth: 1240,
              child: isWideWorkspace
                  ? Padding(
                      padding: const EdgeInsets.fromLTRB(24, 18, 24, 18),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 6,
                            child: ListView(
                              padding: const EdgeInsets.only(right: 12),
                              children: questionStemAndInput,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            flex: 5,
                            child: ListView(
                              children: [
                                _QuestionPaletteCard(
                                  questions: questions,
                                  currentQuestionId: question.id,
                                  latestByQuestion:
                                      summary.latestAttemptByQuestion,
                                  onSelect: _navigateToQuestion,
                                ),
                                const SizedBox(height: 12),
                                ...feedbackAndExplanation,
                              ],
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView(
                      padding: ResponsiveLayout.pagePadding(context),
                      children: [
                        ...questionStemAndInput,
                        if (_hasSubmitted) const SizedBox(height: 12),
                        ...feedbackAndExplanation,
                      ],
                    ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: const BoxDecoration(
              color: AppTheme.cardSurface,
              border: Border(top: BorderSide(color: AppTheme.subtleBorder)),
            ),
            child: SafeArea(
              top: false,
              child: ResponsiveCenter(
                maxWidth: 1240,
                child: Row(
                  children: [
                    OutlinedButton.icon(
                      onPressed: safeIndex > 0
                          ? () => _navigateToQuestion(
                                questions[safeIndex - 1].id,
                              )
                          : null,
                      icon: const Icon(Icons.arrow_back_rounded, size: 18),
                      label: const Text('Previous'),
                    ),
                    const Spacer(),
                    FilledButton.icon(
                      onPressed: safeIndex < questions.length - 1
                          ? () => _navigateToQuestion(
                                questions[safeIndex + 1].id,
                              )
                          : null,
                      icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                      label: const Text('Next Question'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuestionPaletteCard extends StatelessWidget {
  const _QuestionPaletteCard({
    required this.questions,
    required this.currentQuestionId,
    required this.latestByQuestion,
    required this.onSelect,
  });

  final List<Question> questions;
  final String currentQuestionId;
  final Map<String, AttemptRecord> latestByQuestion;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Question Navigator', style: textTheme.titleSmall),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (var i = 0; i < questions.length; i++)
                  Builder(
                    builder: (context) {
                      final q = questions[i];
                      final isCurrent = q.id == currentQuestionId;
                      final attempt = latestByQuestion[q.id];

                      Color bg = AppTheme.mutedSurface;
                      Color border = AppTheme.subtleBorder;
                      Color fg = AppTheme.inkPrimary;

                      if (isCurrent) {
                        bg = AppTheme.primaryBlue;
                        border = AppTheme.primaryBlue;
                        fg = Colors.white;
                      } else if (attempt?.isCorrect == true) {
                        bg = AppTheme.successBg;
                        border = AppTheme.successBorder;
                        fg = AppTheme.successGreen;
                      } else if (attempt?.isCorrect == false) {
                        bg = AppTheme.destructiveBg;
                        border = AppTheme.destructiveBorder;
                        fg = AppTheme.destructiveRed;
                      }

                      return Semantics(
                        button: true,
                        label: 'Question ${i + 1}',
                        child: InkWell(
                          borderRadius: BorderRadius.circular(8),
                          onTap: isCurrent ? null : () => onSelect(q.id),
                          child: Container(
                            width: 40,
                            height: 36,
                            decoration: BoxDecoration(
                              color: bg,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: border),
                            ),
                            child: Center(
                              child: Text(
                                '${i + 1}',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: fg,
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.option,
    required this.isMultiSelect,
    required this.isSelected,
    required this.hasSubmitted,
    required this.showAnswerStatus,
    required this.isCorrectOption,
    required this.onTap,
  });

  final QuestionOption option;
  final bool isMultiSelect;
  final bool isSelected;
  final bool hasSubmitted;
  final bool showAnswerStatus;
  final bool isCorrectOption;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    Color borderColor = AppTheme.subtleBorder;
    Color bgColor = AppTheme.cardSurface;
    double borderWidth = 1;
    Widget? statusIcon;

    if (showAnswerStatus) {
      if (isCorrectOption) {
        borderColor = AppTheme.successGreen;
        bgColor = AppTheme.successBg;
        borderWidth = 2;
        statusIcon = const Icon(
          Icons.check_circle_rounded,
          color: AppTheme.successGreen,
          size: 20,
        );
      } else if (isSelected && !isCorrectOption) {
        borderColor = AppTheme.destructiveRed;
        bgColor = AppTheme.destructiveBg;
        borderWidth = 2;
        statusIcon = const Icon(
          Icons.cancel_rounded,
          color: AppTheme.destructiveRed,
          size: 20,
        );
      }
    } else if (isSelected) {
      borderColor = AppTheme.secondaryBlue;
      bgColor = const Color(0xFFEFF6FF);
      borderWidth = 2;
    }

    return Material(
      color: bgColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: borderColor, width: borderWidth),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: hasSubmitted ? null : onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppTheme.secondaryBlue
                        : AppTheme.mutedSurface,
                    borderRadius: BorderRadius.circular(isMultiSelect ? 6 : 999),
                    border: Border.all(
                      color: isSelected
                          ? AppTheme.secondaryBlue
                          : AppTheme.subtleBorder,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      option.id,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: isSelected ? Colors.white : AppTheme.inkPrimary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    option.text,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight:
                              isSelected ? FontWeight.w600 : FontWeight.w400,
                        ),
                  ),
                ),
                if (statusIcon != null) ...[
                  const SizedBox(width: 8),
                  statusIcon,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NatInputCard extends StatelessWidget {
  const _NatInputCard({
    required this.controller,
    required this.enabled,
    required this.hasSubmitted,
    required this.isCorrect,
  });

  final TextEditingController controller;
  final bool enabled;
  final bool hasSubmitted;
  final bool? isCorrect;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Numerical Answer Type (NAT)',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 8),
            TextField(
              controller: controller,
              enabled: enabled,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
                signed: true,
              ),
              decoration: InputDecoration(
                hintText: 'Enter integer or decimal answer (e.g. 51 or 2.5)',
                suffixIcon: hasSubmitted && isCorrect != null
                    ? Icon(
                        isCorrect!
                            ? Icons.check_circle_rounded
                            : Icons.cancel_rounded,
                        color: isCorrect!
                            ? AppTheme.successGreen
                            : AppTheme.destructiveRed,
                      )
                    : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ResultFeedbackBanner extends StatelessWidget {
  const _ResultFeedbackBanner({
    required this.question,
    required this.evaluationResult,
    required this.showExplanation,
    required this.onToggleExplanation,
  });

  final Question question;
  final bool? evaluationResult;
  final bool showExplanation;
  final VoidCallback onToggleExplanation;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    final PillTone resultTone;
    final IconData resultIcon;
    final String resultLabel;

    if (evaluationResult == null) {
      resultTone = PillTone.warning;
      resultIcon = Icons.help_outline_rounded;
      resultLabel = 'Answer Unverified — Practice Recorded';
    } else if (evaluationResult!) {
      resultTone = PillTone.success;
      resultIcon = Icons.check_circle_outline_rounded;
      resultLabel = question.verificationStatus.isVerified
          ? 'Correct Answer!'
          : 'Matches Provisional Answer (Unverified)';
    } else {
      resultTone = PillTone.error;
      resultIcon = Icons.cancel_outlined;
      resultLabel = question.verificationStatus.isVerified
          ? 'Incorrect Answer'
          : 'Differs from Provisional Answer';
    }

    return Card(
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
                  label: resultLabel,
                  tone: resultTone,
                  icon: resultIcon,
                ),
                StatusPill(
                  label: question.verificationStatus.badgeLabel,
                  tone: question.verificationStatus.isVerified
                      ? PillTone.success
                      : PillTone.warning,
                  icon: question.verificationStatus.isVerified
                      ? Icons.verified_rounded
                      : Icons.info_outline_rounded,
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              'Expected Answer: ${question.formattedCorrectAnswer}',
              style: textTheme.titleSmall,
            ),
            if (!question.verificationStatus.isVerified) ...[
              const SizedBox(height: 4),
              Text(
                'Note: This answer is not from a verified official key. Treat provisional feedback with caution.',
                style: textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: onToggleExplanation,
                icon: Icon(
                  showExplanation
                      ? Icons.expand_less_rounded
                      : Icons.auto_awesome_rounded,
                  size: 18,
                ),
                label: Text(
                  showExplanation
                      ? 'Hide AI Explanation'
                      : 'View AI Explanation & Memory Tip',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GroqExplanationCard extends StatelessWidget {
  const _GroqExplanationCard({
    required this.explanation,
    required this.isFetching,
    required this.isSaving,
    required this.errorMessage,
    required this.onFetchOrRetry,
    this.onSave,
  });

  final QuestionExplanation? explanation;
  final bool isFetching;
  final bool isSaving;
  final String? errorMessage;
  final VoidCallback onFetchOrRetry;
  final VoidCallback? onSave;

  @override
  Widget build(BuildContext context) {
    final exp = explanation;
    final textTheme = Theme.of(context).textTheme;

    if (isFetching && exp == null) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(18),
          child: Row(
            children: [
              SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              SizedBox(width: 12),
              Expanded(
                child: Text('Generating explanation via Groq Appwrite Function...'),
              ),
            ],
          ),
        ),
      );
    }

    if (exp == null || !exp.isAvailable) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const StatusPill(
                label: 'Explanation Temporarily Unavailable',
                tone: PillTone.warning,
                icon: Icons.cloud_off_rounded,
              ),
              const SizedBox(height: 8),
              Text(
                errorMessage ??
                    'The Groq backend explanation service could not be reached or hit a rate limit. Your practice attempt and verified answer check are unaffected.',
                style: textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: isFetching ? null : onFetchOrRetry,
                icon: isFetching
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh_rounded, size: 18),
                label: Text(
                  isFetching ? 'Fetching Explanation...' : 'Fetch Explanation',
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.accentPurpleBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: double.infinity,
            child: Wrap(
              spacing: 8,
              runSpacing: 6,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    const StatusPill(
                      label: 'AI Explanation (Groq)',
                      tone: PillTone.accent,
                      icon: Icons.bolt_rounded,
                    ),
                    StatusPill(
                      label: exp.isSaved
                          ? 'Saved in Appwrite'
                          : 'Unsaved · Re-fetches next time',
                      tone: exp.isSaved ? PillTone.success : PillTone.warning,
                      icon: exp.isSaved
                          ? Icons.cloud_done_outlined
                          : Icons.schedule_rounded,
                    ),
                  ],
                ),
                Text(exp.model, style: textTheme.labelMedium),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (!exp.isSaved && onSave != null)
                FilledButton.icon(
                  onPressed: isSaving ? null : onSave,
                  icon: isSaving
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.save_outlined, size: 18),
                  label: Text(isSaving ? 'Saving...' : 'Save Explanation'),
                ),
              OutlinedButton.icon(
                onPressed: isFetching ? null : onFetchOrRetry,
                icon: isFetching
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh_rounded, size: 18),
                label: Text(isFetching ? 'Regenerating...' : 'Regenerate'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text('Simple Explanation', style: textTheme.titleSmall),
          const SizedBox(height: 4),
          Text(exp.simpleExplanation, style: textTheme.bodyMedium),
          if (exp.stepByStepSolution.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text('Step-by-Step Solution', style: textTheme.titleSmall),
            const SizedBox(height: 6),
            ...exp.stepByStepSolution.map(
              (step) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '•  ',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    Expanded(child: Text(step, style: textTheme.bodyMedium)),
                  ],
                ),
              ),
            ),
          ],
          if (exp.formulasUsed.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text('Formula Used', style: textTheme.titleSmall),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: exp.formulasUsed
                  .map(
                    (f) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.mutedSurface,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppTheme.subtleBorder),
                      ),
                      child: Text(
                        f,
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.inkPrimary,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
          if (exp.whyOtherOptionsAreWrong.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text('Why Other Options Are Wrong', style: textTheme.titleSmall),
            const SizedBox(height: 6),
            ...exp.whyOtherOptionsAreWrong.entries.map(
              (entry) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  'Option ${entry.key}: ${entry.value}',
                  style: textTheme.bodySmall,
                ),
              ),
            ),
          ],
          if (exp.memoryTip.isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.accentPurpleBg,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppTheme.accentPurpleBorder),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.lightbulb_outline_rounded,
                    size: 18,
                    color: AppTheme.accentPurple,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Memory Tip', style: textTheme.titleSmall),
                        const SizedBox(height: 2),
                        Text(exp.memoryTip, style: textTheme.bodySmall),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (exp.commonMistake.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.warningBg,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppTheme.warningBorder),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.warning_amber_rounded,
                    size: 18,
                    color: AppTheme.warningAmber,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Common Mistake to Avoid',
                          style: textTheme.titleSmall,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          exp.commonMistake,
                          style: textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
