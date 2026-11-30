import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/models/app_user.dart';

class AuthState {
  const AuthState({
    this.user,
    this.isLoading = false,
    this.errorMessage,
  });

  final AppUser? user;
  final bool isLoading;
  final String? errorMessage;

  bool get isAuthenticated => user != null;

  AuthState copyWith({
    AppUser? user,
    bool clearUser = false,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AuthState(
      user: clearUser ? null : (user ?? this.user),
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class AuthNotifier extends Notifier<AuthState> {
  @override
  AuthState build() {
    return const AuthState(
      user: AppUser(
        userId: 'usr_rohan_cse_01',
        displayName: 'Rohan Sharma',
        email: 'rohan.sharma@gateprep.in',
        targetBranch: 'GATE CSE',
        targetExamYear: 2026,
      ),
    );
  }

  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    await Future<void>.delayed(const Duration(milliseconds: 350));

    final trimmedEmail = email.trim();
    if (!trimmedEmail.contains('@') || password.length < 6) {
      state = state.copyWith(
        isLoading: false,
        errorMessage:
            'Enter a valid email address and a password of at least 6 characters.',
      );
      return false;
    }

    final namePart = trimmedEmail.split('@').first.replaceAll('.', ' ');
    final formattedName = namePart
        .split(' ')
        .where((part) => part.isNotEmpty)
        .map((part) => '${part[0].toUpperCase()}${part.substring(1)}')
        .join(' ');

    state = state.copyWith(
      isLoading: false,
      clearError: true,
      user: AppUser(
        userId: 'usr_${trimmedEmail.hashCode.abs()}',
        displayName: formattedName.isEmpty ? 'GATE Aspirant' : formattedName,
        email: trimmedEmail,
        targetBranch: 'GATE CSE',
      ),
    );
    return true;
  }

  Future<bool> register({
    required String displayName,
    required String email,
    required String password,
    required String targetBranch,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    await Future<void>.delayed(const Duration(milliseconds: 400));

    final trimmedEmail = email.trim();
    if (displayName.trim().isEmpty ||
        !trimmedEmail.contains('@') ||
        password.length < 6) {
      state = state.copyWith(
        isLoading: false,
        errorMessage:
            'Please provide your name, a valid email, and a password (min 6 chars).',
      );
      return false;
    }

    state = state.copyWith(
      isLoading: false,
      clearError: true,
      user: AppUser(
        userId: 'usr_${trimmedEmail.hashCode.abs()}',
        displayName: displayName.trim(),
        email: trimmedEmail,
        targetBranch: targetBranch,
      ),
    );
    return true;
  }

  void updateTargetBranch(String branch) {
    final current = state.user;
    if (current == null) return;
    state = state.copyWith(user: current.copyWith(targetBranch: branch));
  }

  void toggleAutoExpandExplanation(bool value) {
    final current = state.user;
    if (current == null) return;
    state = state.copyWith(
      user: current.copyWith(autoExpandExplanation: value),
    );
  }

  void clearError() {
    state = state.copyWith(clearError: true);
  }

  void logout() {
    state = state.copyWith(clearUser: true, clearError: true);
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);
