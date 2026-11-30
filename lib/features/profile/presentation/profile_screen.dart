import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/constants/gate_taxonomy.dart';
import '../../../shared/widgets/responsive_layout.dart';
import '../../../shared/widgets/status_pill.dart';
import '../../auth/data/auth_provider.dart';
import '../../practice/data/questions_provider.dart';

/// Light-theme-only Profile & Settings screen (no dark mode controls).
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final user = authState.user;
    final bookmarks = ref.watch(bookmarksProvider);
    final markedForReview = ref.watch(markedForReviewProvider);

    final textTheme = Theme.of(context).textTheme;

    final leftColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: AppTheme.primaryBlue,
                  child: Text(
                    user?.initials ?? 'G',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 18,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user?.displayName ?? 'GATE Aspirant',
                        style: textTheme.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(user?.email ?? '', style: textTheme.bodySmall),
                      const SizedBox(height: 8),
                      const Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          StatusPill(
                            label: 'Session Active',
                            tone: PillTone.success,
                            icon: Icons.verified_user_outlined,
                          ),
                          StatusPill(
                            label: 'Light Theme Active',
                            tone: PillTone.info,
                            icon: Icons.light_mode_outlined,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        Text('EXAM PREFERENCES', style: textTheme.labelSmall),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: DropdownButtonFormField<String>(
              initialValue: user?.targetBranch ?? 'GATE CSE',
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Target GATE Branch',
                prefixIcon: Icon(Icons.school_outlined),
              ),
              items: GateTaxonomy.supportedBranches
                  .map(
                    (branch) => DropdownMenuItem(
                      value: branch,
                      enabled: branch == 'GATE CSE',
                      child: Text(branch, overflow: TextOverflow.ellipsis),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) {
                  ref.read(authProvider.notifier).updateTargetBranch(value);
                }
              },
            ),
          ),
        ),
        const SizedBox(height: 20),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            foregroundColor: AppTheme.destructiveRed,
            side: const BorderSide(
              color: AppTheme.destructiveRed,
              width: 1.5,
            ),
          ),
          onPressed: () => ref.read(authProvider.notifier).logout(),
          icon: const Icon(Icons.logout_rounded),
          label: const Text('Log Out'),
        ),
      ],
    );

    final rightColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('REVISION LISTS', style: textTheme.labelSmall),
        const SizedBox(height: 8),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(
                  Icons.bookmark_rounded,
                  color: AppTheme.primaryBlue,
                ),
                title: const Text('Bookmarked Questions'),
                subtitle: Text('${bookmarks.length} questions saved'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => context.go('/practice?filter=bookmarked'),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(
                  Icons.flag_rounded,
                  color: AppTheme.warningAmber,
                ),
                title: const Text('Marked for Review'),
                subtitle: Text('${markedForReview.length} questions flagged'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => context.go('/practice?filter=review'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Text('STUDY & AI SETTINGS', style: textTheme.labelSmall),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Auto-expand Groq AI Explanations'),
                  subtitle: const Text(
                    'Automatically show step-by-step explanation after submitting an answer',
                  ),
                  value: user?.autoExpandExplanation ?? true,
                  onChanged: (val) => ref
                      .read(authProvider.notifier)
                      .toggleAutoExpandExplanation(val),
                ),
                const Divider(height: 16),
                Row(
                  children: [
                    const Icon(
                      Icons.light_mode_rounded,
                      size: 18,
                      color: AppTheme.primaryBlue,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Display Mode: High-Contrast Light',
                            style: textTheme.titleSmall,
                          ),
                          Text(
                            'Swiss Minimalist light palette optimized for extended reading.',
                            style: textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Profile & Settings')),
      body: ResponsiveCenter(
        maxWidth: 960,
        child: ListView(
          padding: ResponsiveLayout.pagePadding(context),
          children: [
            ResponsiveSplitRow(
              left: leftColumn,
              right: rightColumn,
              breakpoint: 840,
            ),
          ],
        ),
      ),
    );
  }
}
