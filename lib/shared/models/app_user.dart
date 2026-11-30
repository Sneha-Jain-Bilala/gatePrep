/// Authenticated user profile and preferences matching PRD Section 7.1.
class AppUser {
  const AppUser({
    required this.userId,
    required this.displayName,
    required this.email,
    required this.targetBranch,
    this.targetExamYear = 2026,
    this.autoExpandExplanation = true,
    this.createdAt,
    this.updatedAt,
  });

  final String userId;
  final String displayName;
  final String email;
  final String targetBranch;
  final int targetExamYear;
  final bool autoExpandExplanation;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  String get initials {
    final parts = displayName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'G';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  factory AppUser.fromMap(Map<String, dynamic> map) {
    return AppUser(
      userId: (map['userId'] ?? map[r'$id'] ?? '').toString(),
      displayName: (map['displayName'] ?? '').toString(),
      email: (map['email'] ?? '').toString(),
      targetBranch: (map['targetBranch'] ?? 'GATE CSE').toString(),
      targetExamYear: (map['targetExamYear'] as num?)?.toInt() ?? 2026,
      autoExpandExplanation: map['autoExpandExplanation'] as bool? ?? true,
      createdAt: _parseDate(map['createdAt'] ?? map[r'$createdAt']),
      updatedAt: _parseDate(map['updatedAt'] ?? map[r'$updatedAt']),
    );
  }

  Map<String, dynamic> toMap() {
    final now = DateTime.now().toUtc().toIso8601String();
    return {
      'userId': userId,
      'displayName': displayName,
      'email': email,
      'targetBranch': targetBranch,
      'targetExamYear': targetExamYear,
      'autoExpandExplanation': autoExpandExplanation,
      'createdAt': (createdAt ?? DateTime.now()).toUtc().toIso8601String(),
      'updatedAt': now,
    };
  }

  AppUser copyWith({
    String? userId,
    String? displayName,
    String? email,
    String? targetBranch,
    int? targetExamYear,
    bool? autoExpandExplanation,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return AppUser(
      userId: userId ?? this.userId,
      displayName: displayName ?? this.displayName,
      email: email ?? this.email,
      targetBranch: targetBranch ?? this.targetBranch,
      targetExamYear: targetExamYear ?? this.targetExamYear,
      autoExpandExplanation:
          autoExpandExplanation ?? this.autoExpandExplanation,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  static DateTime? _parseDate(Object? value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString());
  }
}
