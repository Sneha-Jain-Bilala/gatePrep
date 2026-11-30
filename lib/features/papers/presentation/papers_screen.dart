import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/constants/gate_taxonomy.dart';
import '../../../core/errors/app_exception.dart';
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

  void _openUploadRoute() {
    context.push('/papers/upload');
  }

  Future<void> _retryJob(UploadedPaper paper) async {
    try {
      await ref.read(papersProvider.notifier).retryJob(paper.id);
    } on AppException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    }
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
      try {
        await ref.read(papersProvider.notifier).deletePaper(paper.id);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Deleted ${paper.displayTitle}')),
          );
        }
      } on AppException catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(e.message)),
          );
        }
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
              onPressed: _openUploadRoute,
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
                              onRetry: () => _retryJob(paper),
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
                                  onRetry: () => _retryJob(first),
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
                                        onRetry: () => _retryJob(second),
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

/// Dedicated route `/papers/upload` for uploading a GATE PYQ PDF and optional
/// official answer key to Appwrite Storage.
class UploadPaperScreen extends ConsumerWidget {
  const UploadPaperScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Upload GATE Paper')),
      body: ResponsiveCenter(
        maxWidth: 680,
        child: _UploadPaperSheet(
          onSubmit: ({
            required examName,
            required branch,
            required int year,
            required session,
            required questionPdfName,
            required questionPdfSizeMb,
            Uint8List? questionPdfBytes,
            String? questionPdfPath,
            String? answerKeyPdfName,
            Uint8List? answerKeyPdfBytes,
            String? answerKeyPdfPath,
            void Function(double progress)? onProgress,
          }) {
            return ref.read(papersProvider.notifier).uploadPaper(
                  examName: examName,
                  branch: branch,
                  year: year,
                  session: session,
                  questionPdfName: questionPdfName,
                  questionPdfSizeMb: questionPdfSizeMb,
                  questionPdfBytes: questionPdfBytes,
                  questionPdfPath: questionPdfPath,
                  answerKeyPdfName: answerKeyPdfName,
                  answerKeyPdfBytes: answerKeyPdfBytes,
                  answerKeyPdfPath: answerKeyPdfPath,
                  onProgress: onProgress,
                );
          },
        ),
      ),
    );
  }
}

typedef _UploadSubmitCallback = Future<void> Function({
  required String examName,
  required String branch,
  required int year,
  required String session,
  required String questionPdfName,
  required double questionPdfSizeMb,
  Uint8List? questionPdfBytes,
  String? questionPdfPath,
  String? answerKeyPdfName,
  Uint8List? answerKeyPdfBytes,
  String? answerKeyPdfPath,
  void Function(double progress)? onProgress,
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
  String? _questionPdfName;
  double _questionPdfSizeMb = 0;
  Uint8List? _questionPdfBytes;
  String? _questionPdfPath;

  String? _answerKeyPdfName;
  double _answerKeyPdfSizeMb = 0;
  Uint8List? _answerKeyPdfBytes;
  String? _answerKeyPdfPath;

  String? _validationError;
  bool _isUploading = false;
  double _uploadProgress = 0;

  @override
  void dispose() {
    _sessionController.dispose();
    super.dispose();
  }

  Future<void> _pickQuestionPdf() async {
    final picked = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['pdf'],
    );
    if (picked == null) return;
    if (!picked.name.toLowerCase().endsWith('.pdf')) {
      setState(() {
        _validationError = 'Please select a valid .pdf file.';
      });
      return;
    }
    final bytes = await picked.readAsBytes();
    final sizeBytes = await picked.length() ?? bytes.length;
    if (!mounted) return;
    setState(() {
      _questionPdfName = picked.name;
      _questionPdfSizeMb = sizeBytes / (1024 * 1024);
      _questionPdfBytes = bytes;
      _questionPdfPath = picked.path;
      _validationError = null;
    });
  }

  Future<void> _pickOrClearAnswerKeyPdf() async {
    if (_answerKeyPdfName != null) {
      setState(() {
        _answerKeyPdfName = null;
        _answerKeyPdfSizeMb = 0;
        _answerKeyPdfBytes = null;
        _answerKeyPdfPath = null;
      });
      return;
    }
    final picked = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['pdf'],
    );
    if (picked == null) return;
    if (!picked.name.toLowerCase().endsWith('.pdf')) {
      setState(() {
        _validationError = 'Answer key must be a valid .pdf file.';
      });
      return;
    }
    final bytes = await picked.readAsBytes();
    final sizeBytes = await picked.length() ?? bytes.length;
    if (!mounted) return;
    setState(() {
      _answerKeyPdfName = picked.name;
      _answerKeyPdfSizeMb = sizeBytes / (1024 * 1024);
      _answerKeyPdfBytes = bytes;
      _answerKeyPdfPath = picked.path;
      _validationError = null;
    });
  }

  Future<void> _submit() async {
    if (_questionPdfName == null ||
        !_questionPdfName!.toLowerCase().endsWith('.pdf')) {
      setState(() {
        _validationError =
            'Please select a valid .pdf question paper before uploading.';
      });
      return;
    }

    setState(() {
      _isUploading = true;
      _uploadProgress = 0;
      _validationError = null;
    });

    try {
      await widget.onSubmit(
        examName: _branch,
        branch: _branch,
        year: _year,
        session: _sessionController.text.trim(),
        questionPdfName: _questionPdfName!,
        questionPdfSizeMb: _questionPdfSizeMb,
        questionPdfBytes: _questionPdfBytes,
        questionPdfPath: _questionPdfPath,
        answerKeyPdfName: _answerKeyPdfName,
        answerKeyPdfBytes: _answerKeyPdfBytes,
        answerKeyPdfPath: _answerKeyPdfPath,
        onProgress: (p) {
          if (mounted) {
            setState(() => _uploadProgress = p.clamp(0.0, 1.0));
          }
        },
      );
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('PDF uploaded to Appwrite Storage'),
        ),
      );
    } on AppException catch (e) {
      if (mounted) {
        setState(() {
          _isUploading = false;
          _validationError = e.message;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isUploading = false;
          _validationError = 'Upload failed. Please check your connection and retry.';
        });
      }
    }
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
                      ? '${_questionPdfSizeMb.toStringAsFixed(2)} MB · application/pdf validated'
                      : 'Tap to pick PDF from device storage',
                ),
                trailing: TextButton(
                  onPressed: _isUploading ? null : _pickQuestionPdf,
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
                      ? '${_answerKeyPdfSizeMb.toStringAsFixed(2)} MB · Ready to match answers'
                      : 'Optional: tap to attach official key PDF',
                ),
                trailing: TextButton(
                  onPressed: _isUploading ? null : _pickOrClearAnswerKeyPdf,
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
                    onChanged: _isUploading
                        ? null
                        : (v) {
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
                    onChanged: _isUploading
                        ? null
                        : (v) {
                            if (v != null) setState(() => _year = v);
                          },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _sessionController,
              enabled: !_isUploading,
              decoration: const InputDecoration(
                labelText: 'Session / Paper Code (Optional)',
                hintText: 'e.g. Set 1 or Shift 2',
              ),
            ),
            if (_isUploading) ...[
              const SizedBox(height: 14),
              LinearProgressIndicator(
                value: _uploadProgress > 0 ? _uploadProgress : null,
              ),
              const SizedBox(height: 6),
              Text(
                'Uploading to Appwrite Storage (${(_uploadProgress * 100).round()}%)...',
                style: textTheme.bodySmall,
              ),
            ],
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
              onPressed: _isUploading ? null : _submit,
              icon: const Icon(Icons.cloud_upload_outlined, size: 18),
              label: Text(
                _isUploading ? 'Uploading...' : 'Start Upload & Extract',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
