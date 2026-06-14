class UserModel {
  final int id;
  final String username;
  final String email;
  final int level;
  final int exp;
  final int coins;
  final int lives;
  final bool isCompany;
  final String currentStatus;
  final String interestedField;
  final String organization;
  final String hiringFocus;
  final String? linkedinUrl;
  final String? githubUrl;
  final bool isSuperuser;
  final String? avatarUrl;
  final String? unlimitedLivesUntil;
  final String? lastActiveAt;
  final String? xpBoosterUntil;
  final String? coinBoosterUntil;

  UserModel({
    required this.id,
    required this.username,
    required this.email,
    required this.level,
    required this.exp,
    required this.coins,
    required this.lives,
    required this.isCompany,
    required this.currentStatus,
    required this.interestedField,
    required this.organization,
    required this.hiringFocus,
    this.linkedinUrl,
    this.githubUrl,
    required this.isSuperuser,
    this.avatarUrl,
    this.unlimitedLivesUntil,
    this.lastActiveAt,
    this.xpBoosterUntil,
    this.coinBoosterUntil,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] ?? 0,
      username: json['username'] ?? '',
      email: json['email'] ?? '',
      level: json['level'] ?? 1,
      exp: json['exp'] ?? 0,
      coins: json['coins'] ?? 0,
      lives: json['lives'] ?? 5,
      isCompany: json['is_company'] ?? false,
      currentStatus: json['current_status'] ?? '',
      interestedField: json['interested_field'] ?? '',
      organization: json['organization'] ?? '',
      hiringFocus: json['hiring_focus'] ?? '',
      linkedinUrl: json['linkedin_url'],
      githubUrl: json['github_url'],
      isSuperuser: json['is_superuser'] ?? false,
      avatarUrl: json['avatar_url'],
      unlimitedLivesUntil: json['unlimited_lives_until'],
      lastActiveAt: json['last_active_at'],
      xpBoosterUntil: json['xp_booster_until'],
      coinBoosterUntil: json['coin_booster_until'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'username': username,
      'email': email,
      'level': level,
      'exp': exp,
      'coins': coins,
      'lives': lives,
      'is_company': isCompany,
      'current_status': currentStatus,
      'interested_field': interestedField,
      'organization': organization,
      'hiring_focus': hiringFocus,
      'linkedin_url': linkedinUrl,
      'github_url': githubUrl,
      'is_superuser': isSuperuser,
      'avatar_url': avatarUrl,
      'unlimited_lives_until': unlimitedLivesUntil,
      'last_active_at': lastActiveAt,
      'xp_booster_until': xpBoosterUntil,
      'coin_booster_until': coinBoosterUntil,
    };
  }
}
