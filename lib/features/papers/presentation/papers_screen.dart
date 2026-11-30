import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/constants/gate_taxonomy.dart';
import '../../../shared/models/uploaded_paper.dart';
import '../../../shared/widgets/responsive_layout.dart';
import '../../../shared/widgets/status_pill.dart';
import '../data/papers_provider.dart';

enum _PaperFilter { all, completed, needsReview, processing, failed }

class PapersScreen extends ConsumerStatefulWidget {
  const PapersScreen({super.key});

  @override
  ConsumerState<PapersScreen> createState() => _PapersScreenState();
}

class _PapersScreenState extends ConsumerState<PapersScreen> {
  _PaperFilter _filter = _PaperFilter.all;

  void _openUploadSheet() {
    ResponsiveLayout.showAdaptiveSheetOrDialog<void>(
      context: context,
      builder: (context) => _UploadPaperSheet(
        onSubmit: ({
          required examName,
          required branch,
          required int year,
          required session,
          required questionPdfName,
          required questionPdfSizeMb,
          String? answerKeyPdfName,
        }) {
          ref.read(papersProvider.notifier).uploadPaper(
                examName: examName,
                branch: branch,
                year: year,
                session: session,
                questionPdfName: questionPdfName,
                questionPdfSizeMb: questionPdfSizeMb,
                answerKeyPdfName: answerKeyPdfName,
              );
        },
      ),
    );
  }

  Future<void> _confirmDelete(UploadedPaper paper) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Paper?'),
        content: Text(
          'Delete "${paper.displayTitle}" and its private extracted records? This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.destructiveRed,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      ref.read(papersProvider.notifier).deletePaper(paper.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Deleted ${paper.displayTitle}')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final papers = ref.watch(papersProvider);
    final textTheme = Theme.of(context).textTheme;

    final filtered = papers.where((paper) {
      switch (_filter) {
        case _PaperFilter.all:
          return true;
        case _PaperFilter.completed:
          return paper.status == PaperProcessingStatus.completed;
        case _PaperFilter.needsReview:
          return paper.status == PaperProcessingStatus.needsReview;
        case _PaperFilter.processing:
          return paper.status.isInProgress;
        case _PaperFilter.failed:
          return paper.status == PaperProcessingStatus.failed;
      }
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Uploaded Papers'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton.icon(
              onPressed: _openUploadSheet,
              icon: const Icon(Icons.upload_file_rounded, size: 18),
              label: const Text('Upload PDF'),
              style: FilledButton.styleFrom(
                minimumSize: const Size(48, 40),
                padding: const EdgeInsets.symmetric(horizontal: 14),
              ),
            ),
          ),
        ],
      ),
      body: ResponsiveCenter(
        child: ListView(
          padding: ResponsiveLayout.pagePadding(context),
          children: [
            Container(
              padding: const EdgeInsets.all(14),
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
                      Icons.auto_awesome_rounded,
                      color: AppTheme.accentPurple,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Upload a GATE question paper PDF and optional official answer key. Extraction & Groq classification run asynchronously on the backend.',
                      style: textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _FilterChipItem(
                  label: 'All (${papers.length})',
                  selected: _filter == _PaperFilter.all,
                  onTap: () => setState(() => _filter = _PaperFilter.all),
                ),
                _FilterChipItem(
                  label:
                      'Completed (${papers.where((p) => p.status == PaperProcessingStatus.completed).length})',
                  selected: _filter == _PaperFilter.completed,
                  onTap: () => setState(() => _filter = _PaperFilter.completed),
                ),
                _FilterChipItem(
                  label:
                      'Needs Review (${papers.where((p) => p.status == PaperProcessingStatus.needsReview).length})',
                  selected: _filter == _PaperFilter.needsReview,
                  onTap: () =>
                      setState(() => _filter = _PaperFilter.needsReview),
                ),
                _FilterChipItem(
                  label:
                      'Processing (${papers.where((p) => p.status.isInProgress).length})',
                  selected: _filter == _PaperFilter.processing,
                  onTap: () =>
                      setState(() => _filter = _PaperFilter.processing),
                ),
                _FilterChipItem(
                  label:
                      'Failed (${papers.where((p) => p.status == PaperProcessingStatus.failed).length})',
                  selected: _filter == _PaperFilter.failed,
                  onTap: () => setState(() => _filter = _PaperFilter.failed),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (filtered.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.folder_open_rounded,
                        size: 40,
                        color: AppTheme.inkMuted,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'No papers in this state',
                        style: textTheme.titleSmall,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Upload a GATE question paper PDF to extract and classify questions.',
                        textAlign: TextAlign.center,
                        style: textTheme.bodySmall,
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
                        for (final paper in filtered)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _PaperCard(
                              paper: paper,
                              onOpenDetail: () =>
                                  context.push('/papers/${paper.id}'),
                              onRetry: () => ref
                                  .read(papersProvider.notifier)
                                  .retryJob(paper.id),
                              onDelete: () => _confirmDelete(paper),
                            ),
                          ),
                      ],
                    );
                  }

                  final rows = <Widget>[];
                  for (var i = 0; i < filtered.length; i += 2) {
                    final first = filtered[i];
                    final second =
                        i + 1 < filtered.length ? filtered[i + 1] : null;
                    rows.add(
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(
                                child: _PaperCard(
                                  paper: first,
                                  stretchHeight: true,
                                  onOpenDetail: () =>
                                      context.push('/papers/${first.id}'),
                                  onRetry: () => ref
                                      .read(papersProvider.notifier)
                                      .retryJob(first.id),
                                  onDelete: () => _confirmDelete(first),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: second == null
                                    ? const SizedBox.shrink()
                                    : _PaperCard(
                                        paper: second,
                                        stretchHeight: true,
                                        onOpenDetail: () => context
                                            .push('/papers/${second.id}'),
                                        onRetry: () => ref
                                            .read(papersProvider.notifier)
                                            .retryJob(second.id),
                                        onDelete: () => _confirmDelete(second),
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

class _FilterChipItem extends StatelessWidget {
  const _FilterChipItem({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
    );
  }
}

class _PaperCard extends StatelessWidget {
  const _PaperCard({
    required this.paper,
    required this.onOpenDetail,
    required this.onRetry,
    required this.onDelete,
    this.stretchHeight = false,
  });

  final UploadedPaper paper;
  final VoidCallback onOpenDetail;
  final VoidCallback onRetry;
  final VoidCallback onDelete;
  final bool stretchHeight;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final (tone, icon) = _statusStyle(paper.status);

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onOpenDetail,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: stretchHeight ? MainAxisSize.max : MainAxisSize.min,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(paper.displayTitle, style: textTheme.titleMedium),
                        const SizedBox(height: 4),
                        Text(
                          '${paper.questionPdfName} (${paper.questionPdfSizeMb.toStringAsFixed(1)} MB)',
                          style: textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  PopupMenuButton<String>(
                    tooltip: 'Paper options',
                    onSelected: (value) {
                      if (value == 'open') onOpenDetail();
                      if (value == 'delete') onDelete();
                    },
                    itemBuilder: (context) => const [
                      PopupMenuItem(
                        value: 'open',
                        child: Text('Paper Details & Review'),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Text('Delete Paper'),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  StatusPill(
                    label: paper.status.isInProgress
                        ? '${paper.status.label} (${paper.progress}%)'
                        : paper.status.label,
                    tone: tone,
                    icon: icon,
                  ),
                  StatusPill(
                    label: paper.answerKeyPdfName != null
                        ? 'Answer Key Attached'
                        : 'No Answer Key',
                    tone: paper.answerKeyPdfName != null
                        ? PillTone.info
                        : PillTone.neutral,
                    icon: paper.answerKeyPdfName != null
                        ? Icons.verified_outlined
                        : Icons.help_outline_rounded,
                  ),
                ],
              ),
              if (paper.status.isInProgress) ...[
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: paper.progress / 100,
                    minHeight: 6,
                    backgroundColor: AppTheme.mutedSurface,
                    color: AppTheme.secondaryBlue,
                  ),
                ),
              ],
              const SizedBox(height: 10),
              Text(
                paper.errorMessage ?? paper.statusMessage,
                style: textTheme.bodySmall?.copyWith(
                  color: paper.status == PaperProcessingStatus.failed
                      ? AppTheme.destructiveRed
                      : AppTheme.inkMuted,
                ),
              ),
              if (stretchHeight) const Spacer(),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${paper.totalQuestions} Qs extracted',
                      style: textTheme.labelMedium,
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (paper.status == PaperProcessingStatus.failed)
                    OutlinedButton.icon(
                      onPressed: onRetry,
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: const Text('Retry Job'),
                    )
                  else
                    OutlinedButton.icon(
                      onPressed: onOpenDetail,
                      icon: Icon(
                        paper.status == PaperProcessingStatus.needsReview
                            ? Icons.edit_note_rounded
                            : Icons.arrow_forward_rounded,
                        size: 18,
                      ),
                      label: Text(
                        paper.status == PaperProcessingStatus.needsReview
                            ? 'Review & Fix'
                            : 'View Questions',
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

  (PillTone, IconData) _statusStyle(PaperProcessingStatus status) {
    switch (status) {
      case PaperProcessingStatus.completed:
        return (PillTone.success, Icons.check_circle_outline_rounded);
      case PaperProcessingStatus.needsReview:
        return (PillTone.warning, Icons.warning_amber_rounded);
      case PaperProcessingStatus.failed:
        return (PillTone.error, Icons.error_outline_rounded);
      default:
        return (PillTone.info, Icons.sync_rounded);
    }
  }
}

typedef _UploadSubmitCallback = void Function({
  required String examName,
  required String branch,
  required int year,
  required String session,
  required String questionPdfName,
  required double questionPdfSizeMb,
  String? answerKeyPdfName,
});

class _UploadPaperSheet extends StatefulWidget {
  const _UploadPaperSheet({required this.onSubmit});

  final _UploadSubmitCallback onSubmit;

  @override
  State<_UploadPaperSheet> createState() => _UploadPaperSheetState();
}

class _UploadPaperSheetState extends State<_UploadPaperSheet> {
  final _sessionController = TextEditingController(text: 'Set 1');
  String _branch = GateTaxonomy.supportedBranches.first;
  int _year = 2025;
  String? _questionPdfName = 'GATE_CSE_2025_Set1.pdf';
  double _questionPdfSizeMb = 4.2;
  String? _answerKeyPdfName;
  String? _validationError;

  @override
  void dispose() {
    _sessionController.dispose();
    super.dispose();
  }

  void _pickSampleQuestionPdf() {
    setState(() {
      _questionPdfName = 'GATE_CSE_${_year}_QuestionPaper.pdf';
      _questionPdfSizeMb = 4.5;
      _validationError = null;
    });
  }

  void _toggleAnswerKeyPdf() {
    setState(() {
      _answerKeyPdfName = _answerKeyPdfName == null
          ? 'GATE_CSE_${_year}_OfficialKey.pdf'
          : null;
    });
  }

  void _submit() {
    if (_questionPdfName == null ||
        !_questionPdfName!.toLowerCase().endsWith('.pdf')) {
      setState(() {
        _validationError =
            'Please select a valid .pdf question paper before uploading.';
      });
      return;
    }

    widget.onSubmit(
      examName: 'GATE CSE',
      branch: _branch,
      year: _year,
      session: _sessionController.text.trim(),
      questionPdfName: _questionPdfName!,
      questionPdfSizeMb: _questionPdfSizeMb,
      answerKeyPdfName: _answerKeyPdfName,
    );
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('PDF uploaded · Background extraction job started'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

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
            Text('Upload PYQ Paper & Answer Key', style: textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              'Select a question paper PDF (MIME validated) and an optional official answer key PDF.',
              style: textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            Card(
              child: ListTile(
                leading: const Icon(
                  Icons.picture_as_pdf_rounded,
                  color: AppTheme.primaryBlue,
                ),
                title: Text(
                  _questionPdfName ?? 'Select Question Paper PDF *',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  _questionPdfName != null
                      ? '${_questionPdfSizeMb.toStringAsFixed(1)} MB · application/pdf validated'
                      : 'Tap to pick PDF from device storage',
                ),
                trailing: TextButton(
                  onPressed: _pickSampleQuestionPdf,
                  child: Text(_questionPdfName == null ? 'Choose' : 'Change'),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Card(
              child: ListTile(
                leading: Icon(
                  Icons.verified_outlined,
                  color: _answerKeyPdfName != null
                      ? AppTheme.successGreen
                      : AppTheme.inkMuted,
                ),
                title: Text(
                  _answerKeyPdfName ?? 'Official Answer Key PDF (Optional)',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  _answerKeyPdfName != null
                      ? '1.1 MB · Ready to match answers'
                      : 'Optional: tap to attach official key PDF',
                ),
                trailing: TextButton(
                  onPressed: _toggleAnswerKeyPdf,
                  child: Text(_answerKeyPdfName == null ? 'Attach' : 'Remove'),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _branch,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Branch'),
                    items: GateTaxonomy.supportedBranches
                        .map(
                          (b) => DropdownMenuItem(
                            value: b,
                            enabled: b == 'GATE CSE',
                            child: Text(b, overflow: TextOverflow.ellipsis),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _branch = v);
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonFormField<int>(
                    initialValue: _year,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Year'),
                    items: [2025, 2024, 2023, 2022, 2021, 2020]
                        .map(
                          (y) => DropdownMenuItem(value: y, child: Text('$y')),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _year = v);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _sessionController,
              decoration: const InputDecoration(
                labelText: 'Session / Paper Code (Optional)',
                hintText: 'e.g. Set 1 or Shift 2',
              ),
            ),
            if (_validationError != null) ...[
              const SizedBox(height: 10),
              Text(
                _validationError!,
                style: const TextStyle(
                  color: AppTheme.destructiveRed,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _submit,
              icon: const Icon(Icons.cloud_upload_outlined, size: 18),
              label: const Text('Start Upload & Extract'),
            ),
          ],
        ),
      ),
    );
  }
}
