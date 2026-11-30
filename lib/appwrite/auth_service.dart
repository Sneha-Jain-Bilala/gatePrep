import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart' as models;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/config/appwrite_config.dart';
import '../core/errors/app_exception.dart';
import '../shared/models/app_user.dart';
import 'appwrite_client.dart';

/// Authentication & user profile service backed by Appwrite Account and
/// `user_profiles` table (PRD Section 4.1 & 7.1).
class AuthService {
  AuthService(this._services);

  final AppwriteServices _services;

  Account get _account => _services.account;
  TablesDB get _tablesDB => _services.tablesDB;

  /// Restores the currently authenticated Appwrite user and their `user_profiles`
  /// record, or returns `null` when no active session exists.
  Future<AppUser?> getCurrentUser() async {
    if (!AppwriteConfig.isConfigured) return null;
    try {
      final accountUser = await _account.get();
      return await _loadOrCreateProfile(accountUser);
    } on AppwriteException catch (e) {
      if (e.code == 401) {
        return null;
      }
      throw AppException(
        _friendlyAuthError(e),
        code: e.code,
        cause: e,
      );
    }
  }

  /// Authenticates with email and password via Appwrite Sessions.
  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    _ensureConfigured();
    try {
      await _account.createEmailPasswordSession(
        email: email.trim(),
        password: password,
      );
      final accountUser = await _account.get();
      return await _loadOrCreateProfile(accountUser);
    } on AppwriteException catch (e) {
      throw AppException(_friendlyAuthError(e), code: e.code, cause: e);
    }
  }

  /// Registers a new student account, creates a session, and persists their
  /// `user_profiles` row with owner-only permissions.
  Future<AppUser> register({
    required String displayName,
    required String email,
    required String password,
    required String targetBranch,
  }) async {
    _ensureConfigured();
    try {
      final trimmedName = displayName.trim();
      final trimmedEmail = email.trim();
      await _account.create(
        userId: ID.unique(),
        email: trimmedEmail,
        password: password,
        name: trimmedName,
      );
      await _account.createEmailPasswordSession(
        email: trimmedEmail,
        password: password,
      );
      final accountUser = await _account.get();
      final profile = AppUser(
        userId: accountUser.$id,
        displayName: trimmedName.isEmpty ? accountUser.name : trimmedName,
        email: accountUser.email,
        targetBranch: targetBranch,
        createdAt: DateTime.now().toUtc(),
        updatedAt: DateTime.now().toUtc(),
      );
      await _upsertProfileRow(profile);
      return profile;
    } on AppwriteException catch (e) {
      throw AppException(_friendlyAuthError(e), code: e.code, cause: e);
    }
  }

  Future<void> updateProfile(AppUser user) async {
    _ensureConfigured();
    try {
      await _upsertProfileRow(
        user.copyWith(updatedAt: DateTime.now().toUtc()),
      );
      await _account.updatePrefs(prefs: {
        'targetBranch': user.targetBranch,
        'targetExamYear': user.targetExamYear,
        'autoExpandExplanation': user.autoExpandExplanation,
      });
    } on AppwriteException catch (e) {
      throw AppException(_friendlyAuthError(e), code: e.code, cause: e);
    }
  }

  /// Sends a password recovery email via Appwrite Account recovery.
  Future<void> sendPasswordRecovery({
    required String email,
    String? recoveryUrl,
  }) async {
    _ensureConfigured();
    final trimmed = email.trim();
    if (!trimmed.contains('@')) {
      throw const AppException('Enter a valid email address.');
    }
    try {
      final baseUrl = Uri.tryParse(AppwriteConfig.endpoint);
      final fallbackUrl = recoveryUrl ??
          (baseUrl != null
              ? '${baseUrl.scheme}://${baseUrl.host}/reset-password'
              : 'https://gateprep.app/reset-password');
      await _account.createRecovery(email: trimmed, url: fallbackUrl);
    } on AppwriteException catch (e) {
      throw AppException(_friendlyAuthError(e), code: e.code, cause: e);
    }
  }

  /// Generates a short-lived JWT for authenticating Python FastAPI requests.
  Future<String?> createJwt() async {
    if (!AppwriteConfig.isConfigured) return null;
    try {
      final jwt = await _account.createJWT();
      return jwt.jwt;
    } on AppwriteException {
      return null;
    }
  }

  Future<void> logout() async {
    if (!AppwriteConfig.isConfigured) return;
    try {
      await _account.deleteSession(sessionId: 'current');
    } on AppwriteException catch (e) {
      if (e.code != 401) {
        throw AppException(_friendlyAuthError(e), code: e.code, cause: e);
      }
    }
  }

  Future<AppUser> _loadOrCreateProfile(models.User accountUser) async {
    try {
      final row = await _tablesDB.getRow(
        databaseId: AppwriteConfig.databaseId,
        tableId: AppwriteConfig.userProfilesCollectionId,
        rowId: accountUser.$id,
      );
      return AppUser.fromMap(row.data);
    } on AppwriteException catch (e) {
      if (e.code == 404) {
        final prefs = accountUser.prefs.data;
        final fallbackUser = AppUser(
          userId: accountUser.$id,
          displayName: accountUser.name.isEmpty
              ? accountUser.email.split('@').first
              : accountUser.name,
          email: accountUser.email,
          targetBranch: (prefs['targetBranch'] ?? 'GATE CSE').toString(),
          targetExamYear: (prefs['targetExamYear'] as num?)?.toInt() ?? 2026,
          autoExpandExplanation:
              prefs['autoExpandExplanation'] as bool? ?? true,
          createdAt: DateTime.now().toUtc(),
          updatedAt: DateTime.now().toUtc(),
        );
        try {
          await _upsertProfileRow(fallbackUser);
        } on AppwriteException {
          // Allow login even if profile table write fails transiently.
        }
        return fallbackUser;
      }
      rethrow;
    }
  }

  Future<void> _upsertProfileRow(AppUser user) async {
    final permissions = [
      Permission.read(Role.user(user.userId)),
      Permission.update(Role.user(user.userId)),
      Permission.delete(Role.user(user.userId)),
    ];
    await _tablesDB.upsertRow(
      databaseId: AppwriteConfig.databaseId,
      tableId: AppwriteConfig.userProfilesCollectionId,
      rowId: user.userId,
      data: user.toMap(),
      permissions: permissions,
    );
  }

  void _ensureConfigured() {
    if (!AppwriteConfig.isConfigured) {
      throw const AppException(
        'Appwrite is not configured yet. Provide APPWRITE_ENDPOINT and APPWRITE_PROJECT_ID.',
      );
    }
  }

  String _friendlyAuthError(AppwriteException e) {
    switch (e.code) {
      case 401:
        return 'Invalid email or password. Please check your credentials and try again.';
      case 409:
        return 'An account with this email already exists. Try signing in instead.';
      case 429:
        return 'Too many attempts. Please wait a moment and try again.';
      default:
        return e.message ?? 'Authentication failed. Please try again.';
    }
  }
}

final authServiceProvider = Provider<AuthService>((ref) {
  return AuthService(ref.watch(appwriteServicesProvider));
});
