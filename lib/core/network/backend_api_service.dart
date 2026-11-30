import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../../appwrite/auth_service.dart';
import '../../shared/models/question.dart';
import '../config/appwrite_config.dart';
import '../errors/app_exception.dart';

/// Client for the FastAPI PDF processing & Groq explanation backend
/// defined in PRD Section 8.
class BackendApiService {
  BackendApiService(this._authService);

  final AuthService _authService;

  Uri _uri(String path) {
    final base = AppwriteConfig.backendApiUrl.trim().replaceAll(RegExp(r'/+$'), '');
    return Uri.parse('$base$path');
  }

  Future<Map<String, String>> _authHeaders() async {
    final jwt = await _authService.createJwt();
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (jwt != null && jwt.isNotEmpty) 'Authorization': 'Bearer $jwt',
    };
  }

  /// PRD 8.1: `POST /api/v1/papers/process`
  Future<String?> enqueuePaperProcessing({
    required String paperId,
    required String questionPdfFileId,
    String? answerKeyPdfFileId,
  }) async {
    if (!AppwriteConfig.hasBackendApi) return null;
    final res = await http.post(
      _uri('/api/v1/papers/process'),
      headers: await _authHeaders(),
      body: jsonEncode({
        'paperId': paperId,
        'questionPdfFileId': questionPdfFileId,
        'answerKeyPdfFileId': ?answerKeyPdfFileId,
      }),
    );
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw AppException(
        'Processing backend returned HTTP ${res.statusCode}.',
        code: res.statusCode,
      );
    }
    final decoded = jsonDecode(res.body) as Map<String, dynamic>;
    return decoded['jobId']?.toString();
  }

  /// PRD 8.3: `POST /api/v1/jobs/{jobId}/retry`
  Future<void> retryJob(String jobId) async {
    if (!AppwriteConfig.hasBackendApi) return;
    final res = await http.post(
      _uri('/api/v1/jobs/$jobId/retry'),
      headers: await _authHeaders(),
    );
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw AppException(
        'Failed to retry processing job (HTTP ${res.statusCode}).',
        code: res.statusCode,
      );
    }
  }

  /// PRD 8.4: `POST /api/v1/questions/{questionId}/explanation`
  Future<QuestionExplanation?> requestExplanation(String questionId) async {
    if (!AppwriteConfig.hasBackendApi) return null;
    final res = await http.post(
      _uri('/api/v1/questions/$questionId/explanation'),
      headers: await _authHeaders(),
    );
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw AppException(
        'Groq explanation service unavailable (HTTP ${res.statusCode}).',
        code: res.statusCode,
      );
    }
    final decoded = jsonDecode(res.body) as Map<String, dynamic>;
    return QuestionExplanation.fromMap(decoded);
  }
}

final backendApiServiceProvider = Provider<BackendApiService>((ref) {
  return BackendApiService(ref.watch(authServiceProvider));
});
