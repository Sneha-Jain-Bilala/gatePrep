/// Authenticated user profile and preferences matching PRD Section 7.1.
class AppUser {
  const AppUser({
    required this.userId,
    required this.displayName,
    required this.email,
    required this.targetBranch,
    this.targetExamYear = 2025,
    this.autoExpandExplanation = true,
  });

  final String userId;
  final String displayName;
  final String email;
  final String targetBranch;
  final int targetExamYear;
  final bool autoExpandExplanation;

  String get initials {
    final parts = displayName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'G';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  AppUser copyWith({
    String? userId,
    String? displayName,
    String? email,
    String? targetBranch,
    int? targetExamYear,
    bool? autoExpandExplanation,
  }) {
    return AppUser(
      userId: userId ?? this.userId,
      displayName: displayName ?? this.displayName,
      email: email ?? this.email,
      targetBranch: targetBranch ?? this.targetBranch,
      targetExamYear: targetExamYear ?? this.targetExamYear,
      autoExpandExplanation:
          autoExpandExplanation ?? this.autoExpandExplanation,
    );
  }
}
