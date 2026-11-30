import 'dart:convert';

import 'package:appwrite/appwrite.dart';
import 'package:appwrite/enums.dart' as enums;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/config/appwrite_config.dart';
import '../core/errors/app_exception.dart';
import '../shared/models/question.dart';
import 'appwrite_client.dart';

/// Service for executing Appwrite Functions (`groq-explain` & `process-paper`).
class FunctionsService {
  FunctionsService(this._services);

  final AppwriteServices _services;

  Functions get _functions => _services.functions;

  /// Invokes the `groq-explain` Appwrite Function synchronously and returns an
  /// unsaved [QuestionExplanation] (`isSaved: false`).
  Future<QuestionExplanation> generateExplanation(Question question) async {
    if (!AppwriteConfig.isConfigured) {
      throw const AppException('Appwrite is not configured.');
    }
    try {
      final execution = await _functions.createExecution(
        functionId: AppwriteConfig.groqExplainFunctionId,
        xasync: false,
        method: enums.ExecutionMethod.pOST,
        body: jsonEncode({
          'questionId': question.id,
          'question': {
            'subjectId': question.subjectId,
            'topic': question.topic,
            'subtopic': question.subtopic,
            'marks': question.marks,
            'questionType': question.questionType.apiValue,
            'questionText': question.questionText,
            'codeOrTableSnippet': question.codeOrTableSnippet,
            'options': question.options.map((o) => o.toMap()).toList(),
            'verificationStatus': question.verificationStatus.apiValue,
            'formattedCorrectAnswer': question.formattedCorrectAnswer,
          },
        }),
      );

      final rawBody = execution.responseBody.trim();
      Map<String, dynamic> decoded = const {};
      if (rawBody.isNotEmpty) {
        try {
          final parsed = jsonDecode(rawBody);
          if (parsed is Map<String, dynamic>) {
            decoded = parsed;
          }
        } catch (_) {}
      }

      if (execution.status == enums.ExecutionStatus.failed ||
          execution.responseStatusCode >= 400) {
        final message = decoded['error']?.toString() ??
            (execution.errors.isNotEmpty
                ? execution.errors
                : 'Groq explanation function failed (HTTP ${execution.responseStatusCode}).');
        throw AppException(message, code: execution.responseStatusCode);
      }

      if (decoded.isEmpty ||
          (decoded['simpleExplanation']?.toString().trim().isEmpty ?? true)) {
        throw const AppException(
          'Groq function returned an empty explanation payload.',
        );
      }

      return QuestionExplanation.fromMap(decoded, isSaved: false);
    } on AppwriteException catch (e) {
      throw AppException(
        e.message ?? 'Could not reach Groq Appwrite Function.',
        code: e.code,
        cause: e,
      );
    }
  }

  /// Triggers the `process-paper` Appwrite Function asynchronously.
  Future<String> enqueuePaperProcessing(String paperId) async {
    if (!AppwriteConfig.isConfigured) {
      throw const AppException('Appwrite is not configured.');
    }
    try {
      final execution = await _functions.createExecution(
        functionId: AppwriteConfig.processPaperFunctionId,
        xasync: true,
        method: enums.ExecutionMethod.pOST,
        body: jsonEncode({'paperId': paperId}),
      );
      return execution.$id;
    } on AppwriteException catch (e) {
      throw AppException(
        e.message ?? 'Could not trigger paper processing function.',
        code: e.code,
        cause: e,
      );
    }
  }
}

final functionsServiceProvider = Provider<FunctionsService>((ref) {
  return FunctionsService(ref.watch(appwriteServicesProvider));
});
