import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../appwrite/auth_service.dart';
import '../../../core/errors/app_exception.dart';
import '../../../shared/models/app_user.dart';

class AuthState {
  const AuthState({
    this.user,
    this.isInitializing = false,
    this.isLoading = false,
    this.errorMessage,
  });

  final AppUser? user;
  final bool isInitializing;
  final bool isLoading;
  final String? errorMessage;

  bool get isAuthenticated => user != null;

  AuthState copyWith({
    AppUser? user,
    bool clearUser = false,
    bool? isInitializing,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AuthState(
      user: clearUser ? null : (user ?? this.user),
      isInitializing: isInitializing ?? this.isInitializing,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class AuthNotifier extends Notifier<AuthState> {
  @override
  AuthState build() {
    Future.microtask(_restoreSession);
    return const AuthState(isInitializing: true);
  }

  AuthService get _authService => ref.read(authServiceProvider);

  Future<void> _restoreSession() async {
    try {
      final user = await _authService.getCurrentUser();
      state = state.copyWith(
        user: user,
        clearUser: user == null,
        isInitializing: false,
        clearError: true,
      );
    } on AppException catch (e) {
      state = state.copyWith(
        clearUser: true,
        isInitializing: false,
        errorMessage: e.message,
      );
    } catch (_) {
      state = state.copyWith(
        clearUser: true,
        isInitializing: false,
      );
    }
  }

  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);

    final trimmedEmail = email.trim();
    if (!trimmedEmail.contains('@') || password.length < 6) {
      state = state.copyWith(
        isLoading: false,
        errorMessage:
            'Enter a valid email address and a password of at least 6 characters.',
      );
      return false;
    }

    try {
      final user = await _authService.signIn(
        email: trimmedEmail,
        password: password,
      );
      state = state.copyWith(
        user: user,
        isLoading: false,
        clearError: true,
      );
      return true;
    } on AppException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return false;
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Unable to sign in right now. Please try again.',
      );
      return false;
    }
  }

  Future<bool> register({
    required String displayName,
    required String email,
    required String password,
    required String targetBranch,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);

    final trimmedEmail = email.trim();
    if (displayName.trim().isEmpty ||
        !trimmedEmail.contains('@') ||
        password.length < 8) {
      state = state.copyWith(
        isLoading: false,
        errorMessage:
            'Please provide your name, a valid email, and a password (min 8 chars).',
      );
      return false;
    }

    try {
      final user = await _authService.register(
        displayName: displayName,
        email: trimmedEmail,
        password: password,
        targetBranch: targetBranch,
      );
      state = state.copyWith(
        user: user,
        isLoading: false,
        clearError: true,
      );
      return true;
    } on AppException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return false;
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Unable to create account right now. Please try again.',
      );
      return false;
    }
  }

  Future<void> sendPasswordRecovery(String email) async {
    await _authService.sendPasswordRecovery(email: email);
  }

  Future<void> updateTargetBranch(String branch) async {
    final current = state.user;
    if (current == null) return;
    final updated = current.copyWith(targetBranch: branch);
    state = state.copyWith(user: updated);
    try {
      await _authService.updateProfile(updated);
    } on AppException catch (e) {
      state = state.copyWith(user: current, errorMessage: e.message);
    }
  }

  Future<void> toggleAutoExpandExplanation(bool value) async {
    final current = state.user;
    if (current == null) return;
    final updated = current.copyWith(autoExpandExplanation: value);
    state = state.copyWith(user: updated);
    try {
      await _authService.updateProfile(updated);
    } on AppException catch (e) {
      state = state.copyWith(user: current, errorMessage: e.message);
    }
  }

  void clearError() {
    state = state.copyWith(clearError: true);
  }

  Future<void> logout() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await _authService.logout();
    } finally {
      state = state.copyWith(
        clearUser: true,
        isLoading: false,
        clearError: true,
      );
    }
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);
