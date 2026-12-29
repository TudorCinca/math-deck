enum OperatorType { add, sub, mul, div }

extension OperatorTypeX on OperatorType {
  String get symbol {
    switch (this) {
      case OperatorType.add:
        return '+';
      case OperatorType.sub:
        return '-';
      case OperatorType.mul:
        return '×';
      case OperatorType.div:
        return '÷';
    }
  }

  String get math {
    switch (this) {
      case OperatorType.add:
        return '+';
      case OperatorType.sub:
        return '-';
      case OperatorType.mul:
        return '*';
      case OperatorType.div:
        return '/';
    }
  }
}

enum CardThemeType { shonen, scifi, fantasy, cyber, mystery }

class CardItem {
  final String id;
  final int value;
  final String title;
  final String seriesHint;
  final String emoji;
  final CardThemeType theme;

  const CardItem({
    required this.id,
    required this.value,
    required this.title,
    required this.seriesHint,
    required this.emoji,
    required this.theme,
  });
}

class LevelConstraint {
  final String id;
  final String description;
  final List<OperatorType> forbidden;
  final bool mustUseAllCards;
  final int? maxTimeSeconds;

  const LevelConstraint({
    required this.id,
    required this.description,
    this.forbidden = const [],
    this.mustUseAllCards = false,
    this.maxTimeSeconds,
  });
}

class UnlockableFact {
  final String title;
  final String category;
  final String content;

  const UnlockableFact({
    required this.title,
    required this.category,
    required this.content,
  });

  Map<String, dynamic> toJson() => {
        'title': title,
        'category': category,
        'content': content,
      };

  factory UnlockableFact.fromJson(Map<String, dynamic> json) => UnlockableFact(
        title: json['title'] as String? ?? '',
        category: json['category'] as String? ?? '',
        content: json['content'] as String? ?? '',
      );
}

class GameLevel {
  final int id;
  final String title;
  final List<CardItem> cards;
  final int target;
  final LevelConstraint constraint;
  final UnlockableFact reward;
  final String? solution;

  const GameLevel({
    required this.id,
    required this.title,
    required this.cards,
    required this.target,
    required this.constraint,
    required this.reward,
    this.solution,
  });
}

class UserProfile {
  final String id;
  final String name;
  final String email;
  final String password; // demo locale
  final String createdAt;
  final String plan; // free/pro
  final bool emailVerified;
  final String? verificationCode;

  const UserProfile({
    required this.id,
    required this.name,
    required this.email,
    required this.password,
    required this.createdAt,
    required this.plan,
    this.emailVerified = false,
    this.verificationCode,
  });

  UserProfile copyWith({String? plan, bool? emailVerified, String? verificationCode}) => UserProfile(
        id: id,
        name: name,
        email: email,
        password: password,
        createdAt: createdAt,
        plan: plan ?? this.plan,
        emailVerified: emailVerified ?? this.emailVerified,
        verificationCode: verificationCode ?? this.verificationCode,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'password': password,
        'createdAt': createdAt,
        'plan': plan,
        'emailVerified': emailVerified,
        'verificationCode': verificationCode,
      };

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
        id: json['id'] as String? ?? '',
        name: json['name'] as String? ?? '',
        email: json['email'] as String? ?? '',
        password: json['password'] as String? ?? '',
        createdAt: json['createdAt'] as String? ?? '',
        plan: json['plan'] as String? ?? 'free',
        emailVerified: json['emailVerified'] as bool? ?? false,
        verificationCode: json['verificationCode'] as String?,
      );
}

class UserProgress {
  final int xp;
  final int solved;
  final int streakBest;
  final List<int> campaignSolved;
  final List<String> badges;

  const UserProgress({
    this.xp = 0,
    this.solved = 0,
    this.streakBest = 0,
    this.campaignSolved = const [],
    this.badges = const [],
  });

  UserProgress copyWith({
    int? xp,
    int? solved,
    int? streakBest,
    List<int>? campaignSolved,
    List<String>? badges,
  }) =>
      UserProgress(
        xp: xp ?? this.xp,
        solved: solved ?? this.solved,
        streakBest: streakBest ?? this.streakBest,
        campaignSolved: campaignSolved ?? this.campaignSolved,
        badges: badges ?? this.badges,
      );

  Map<String, dynamic> toJson() => {
        'xp': xp,
        'solved': solved,
        'streakBest': streakBest,
        'campaignSolved': campaignSolved,
        'badges': badges,
      };

  factory UserProgress.fromJson(Map<String, dynamic> json) => UserProgress(
        xp: (json['xp'] as num?)?.toInt() ?? 0,
        solved: (json['solved'] as num?)?.toInt() ?? 0,
        streakBest: (json['streakBest'] as num?)?.toInt() ?? 0,
        campaignSolved: (json['campaignSolved'] as List?)?.map((e) => (e as num).toInt()).toList() ?? [],
        badges: (json['badges'] as List?)?.map((e) => e.toString()).toList() ?? [],
      );
}
