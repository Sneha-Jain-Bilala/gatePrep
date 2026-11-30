import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/config/appwrite_config.dart';
import '../../../core/constants/gate_taxonomy.dart';
import '../../../core/errors/app_exception.dart';
import '../../../shared/widgets/responsive_layout.dart';
import '../../../shared/widgets/status_pill.dart';
import '../data/auth_provider.dart';

/// Auth screen built with the ui-ux-pro-max Hero + Features + CTA pattern
/// and light-only Swiss Minimalist styling.
class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({
    super.key,
    this.initialRegisterMode = false,
  });

  final bool initialRegisterMode;

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  late bool _isRegisterMode;
  bool _obscurePassword = true;
  String _selectedBranch = GateTaxonomy.supportedBranches.first;

  @override
  void initState() {
    super.initState();
    _isRegisterMode = widget.initialRegisterMode;
  }

  @override
  void didUpdateWidget(covariant AuthScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialRegisterMode != widget.initialRegisterMode) {
      _isRegisterMode = widget.initialRegisterMode;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final notifier = ref.read(authProvider.notifier);
    if (_isRegisterMode) {
      await notifier.register(
        displayName: _nameController.text,
        email: _emailController.text,
        password: _passwordController.text,
        targetBranch: _selectedBranch,
      );
    } else {
      await notifier.signIn(
        email: _emailController.text,
        password: _passwordController.text,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final textTheme = Theme.of(context).textTheme;
    final isWide = MediaQuery.sizeOf(context).width >= 900;

    final heroPanel = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppTheme.primaryBlue,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.school_rounded,
                color: Colors.white,
                size: 26,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'GATE PYQ Analyzer',
                    style: textTheme.headlineSmall?.copyWith(
                      color: AppTheme.headingBlue,
                    ),
                  ),
                  Text(
                    'Turn previous-year PDFs into a structured practice bank',
                    style: textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        const Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            StatusPill(
              label: 'GATE CSE Ready',
              tone: PillTone.info,
              icon: Icons.computer_rounded,
            ),
            StatusPill(
              label: 'Groq AI Explanations',
              tone: PillTone.accent,
              icon: Icons.bolt_rounded,
            ),
            StatusPill(
              label: 'Private Student Bank',
              tone: PillTone.success,
              icon: Icons.lock_outline_rounded,
            ),
          ],
        ),
        if (isWide) ...[
          const SizedBox(height: 28),
          const _FeatureTile(
            icon: Icons.picture_as_pdf_outlined,
            title: 'PDF & Official Answer Key Parsing',
            subtitle:
                'Upload papers and official keys; extract questions by subject, marks, and topic.',
          ),
          const SizedBox(height: 14),
          const _FeatureTile(
            icon: Icons.quiz_outlined,
            title: 'MCQ, MSQ & NAT Practice Engine',
            subtitle:
                'Attempt real GATE question types with verified answer checking.',
          ),
          const SizedBox(height: 14),
          const _FeatureTile(
            icon: Icons.insights_rounded,
            title: 'Weak-Topic Diagnostics',
            subtitle:
                'Track 1-mark vs 2-mark accuracy and pinpoint topics needing revision.',
          ),
        ],
      ],
    );

    final authFormCard = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppTheme.cardSurface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.accentBorder),
          ),
          child: Form(
            key: _formKey,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (authState.errorMessage != null) ...[
                  Semantics(
                    liveRegion: true,
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.destructiveBg,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppTheme.destructiveBorder),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.error_outline_rounded,
                            color: AppTheme.destructiveRed,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              authState.errorMessage!,
                              style: const TextStyle(
                                color: AppTheme.destructiveRed,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(
                      value: false,
                      label: Text('Sign In'),
                      icon: Icon(Icons.login_rounded, size: 18),
                    ),
                    ButtonSegment(
                      value: true,
                      label: Text('Create Account'),
                      icon: Icon(Icons.person_add_outlined, size: 18),
                    ),
                  ],
                  selected: {_isRegisterMode},
                  onSelectionChanged: (selection) {
                    ref.read(authProvider.notifier).clearError();
                    setState(() => _isRegisterMode = selection.first);
                  },
                ),
                const SizedBox(height: 20),
                if (_isRegisterMode) ...[
                  TextFormField(
                    controller: _nameController,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Full Name',
                      hintText: 'e.g. Rohan Sharma',
                      prefixIcon: Icon(Icons.person_outline_rounded),
                    ),
                    validator: (value) {
                      if (_isRegisterMode &&
                          (value == null || value.trim().isEmpty)) {
                        return 'Please enter your name';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                ],
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email Address',
                    hintText: 'student@example.com',
                    prefixIcon: Icon(Icons.mail_outline_rounded),
                  ),
                  validator: (value) {
                    if (value == null || !value.contains('@')) {
                      return 'Enter a valid email address';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  decoration: InputDecoration(
                    labelText: 'Password',
                    prefixIcon: const Icon(Icons.key_rounded),
                    suffixIcon: IconButton(
                      tooltip:
                          _obscurePassword ? 'Show password' : 'Hide password',
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                      onPressed: () {
                        setState(() => _obscurePassword = !_obscurePassword);
                      },
                    ),
                  ),
                  validator: (value) {
                    final minLen = _isRegisterMode ? 8 : 6;
                    if (value == null || value.length < minLen) {
                      return 'Password must be at least $minLen characters';
                    }
                    return null;
                  },
                ),
                if (_isRegisterMode) ...[
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedBranch,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Target GATE Branch',
                      prefixIcon: Icon(Icons.track_changes_rounded),
                    ),
                    items: GateTaxonomy.supportedBranches
                        .map(
                          (branch) => DropdownMenuItem(
                            value: branch,
                            enabled: branch == 'GATE CSE',
                            child: Text(
                              branch,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => _selectedBranch = value);
                      }
                    },
                  ),
                ],
                if (!_isRegisterMode) ...[
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => context.push(
                        '/auth/forgot-password?email=${Uri.encodeComponent(_emailController.text.trim())}',
                      ),
                      child: const Text('Forgot password?'),
                    ),
                  ),
                ] else
                  const SizedBox(height: 18),
                FilledButton(
                  onPressed: authState.isLoading ? null : _submit,
                  child: authState.isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          _isRegisterMode
                              ? 'Create Student Account'
                              : 'Sign In',
                        ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Text(
          AppwriteConfig.isConfigured
              ? 'Connected to Appwrite (${AppwriteConfig.endpoint})'
              : 'Configure APPWRITE_ENDPOINT and APPWRITE_PROJECT_ID via --dart-define',
          textAlign: TextAlign.center,
          style: textTheme.bodySmall,
        ),
      ],
    );

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: ResponsiveLayout.pagePadding(context),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: isWide ? 980 : 440),
              child: isWide
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(child: heroPanel),
                        const SizedBox(width: 44),
                        Expanded(child: authFormCard),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        heroPanel,
                        const SizedBox(height: 20),
                        authFormCard,
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Dedicated Password Recovery route (`/auth/forgot-password`).
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key, this.initialEmail = ''});

  final String initialEmail;

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  late final TextEditingController _emailController;
  bool _isSending = false;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController(text: widget.initialEmail);
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final targetEmail = _emailController.text.trim();
    setState(() => _isSending = true);
    try {
      await ref.read(authProvider.notifier).sendPasswordRecovery(targetEmail);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Recovery instructions sent to $targetEmail.')),
      );
      context.pop();
    } on AppException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Reset Password')),
      body: ResponsiveCenter(
        maxWidth: 480,
        child: ListView(
          padding: ResponsiveLayout.pagePadding(context),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Appwrite Password Recovery',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Enter your registered email to receive an Appwrite password recovery link.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'Email Address',
                        prefixIcon: Icon(Icons.mail_outline_rounded),
                      ),
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: _isSending ? null : _send,
                      child: Text(
                        _isSending ? 'Sending...' : 'Send Recovery Link',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FeatureTile extends StatelessWidget {
  const _FeatureTile({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.cardSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.subtleBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppTheme.mutedSurface,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 19, color: AppTheme.primaryBlue),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: textTheme.titleSmall),
                const SizedBox(height: 2),
                Text(subtitle, style: textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
