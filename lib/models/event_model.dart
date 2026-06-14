class EventModel {
  final int id;
  final String title;
  final String recruiter;
  final String category;
  final String description;
  final DateTime startTime;
  final DateTime endTime;
  final int totalQuestions;
  final int timeLimitSeconds;
  final String thresholdType;
  final int thresholdValue;
  final bool isLive;
  final bool isUpcoming;
  final bool registered;
  final bool completed;
  final int? score;

  EventModel({
    required this.id,
    required this.title,
    required this.recruiter,
    required this.category,
    required this.description,
    required this.startTime,
    required this.endTime,
    required this.totalQuestions,
    required this.timeLimitSeconds,
    required this.thresholdType,
    required this.thresholdValue,
    required this.isLive,
    required this.isUpcoming,
    required this.registered,
    required this.completed,
    this.score,
  });

  factory EventModel.fromJson(Map<String, dynamic> json) {
    return EventModel(
      id: json['id'] ?? 0,
      title: json['title'] ?? '',
      recruiter: json['recruiter'] ?? '',
      category: json['category'] ?? 'General',
      description: json['description'] ?? '',
      startTime: DateTime.parse(json['start_time']),
      endTime: DateTime.parse(json['end_time']),
      totalQuestions: json['total_questions'] ?? 10,
      timeLimitSeconds: json['time_limit_seconds'] ?? 600,
      thresholdType: json['threshold_type'] ?? 'TIME',
      thresholdValue: json['threshold_value'] ?? 0,
      isLive: json['is_live'] ?? false,
      isUpcoming: json['is_upcoming'] ?? false,
      registered: json['registered'] ?? false,
      completed: json['completed'] ?? false,
      score: json['score'],
    );
  }
}

class EventQuestionModel {
  final int id;
  final int index;
  final String text;
  final String optionA;
  final String optionB;
  final String optionC;
  final String optionD;
  final int marks;

  EventQuestionModel({
    required this.id,
    required this.index,
    required this.text,
    required this.optionA,
    required this.optionB,
    required this.optionC,
    required this.optionD,
    required this.marks,
  });

  factory EventQuestionModel.fromJson(Map<String, dynamic> json) {
    return EventQuestionModel(
      id: json['id'] ?? 0,
      index: json['index'] ?? 0,
      text: json['text'] ?? '',
      optionA: json['option_a'] ?? '',
      optionB: json['option_b'] ?? '',
      optionC: json['option_c'] ?? '',
      optionD: json['option_d'] ?? '',
      marks: json['marks'] ?? 1,
    );
  }
}

class CandidateInfoModel {
  final int id;
  final String username;
  final String email;
  final int level;
  final int exp;
  final String interestedField;
  final String currentStatus;
  final String organization;
  final String? avatarUrl;
  final bool hasNameColor;

  CandidateInfoModel({
    required this.id,
    required this.username,
    required this.email,
    required this.level,
    required this.exp,
    required this.interestedField,
    required this.currentStatus,
    required this.organization,
    this.avatarUrl,
    this.hasNameColor = false,
  });

  factory CandidateInfoModel.fromJson(Map<String, dynamic> json) {
    return CandidateInfoModel(
      id: json['id'] ?? 0,
      username: json['username'] ?? '',
      email: json['email'] ?? '',
      level: json['level'] ?? 1,
      exp: json['exp'] ?? 0,
      interestedField: json['interested_field'] ?? '',
      currentStatus: json['current_status'] ?? '',
      organization: json['organization'] ?? '',
      avatarUrl: json['avatar_url'],
      hasNameColor: json['has_name_color'] ?? false,
    );
  }
}

class EventLeaderboardEntry {
  final String username;
  final String email;
  final int level;
  final int? score;
  final DateTime? completedAt;

  EventLeaderboardEntry({
    required this.username,
    required this.email,
    required this.level,
    this.score,
    this.completedAt,
  });

  factory EventLeaderboardEntry.fromJson(Map<String, dynamic> json) {
    return EventLeaderboardEntry(
      username: json['username'] ?? '',
      email: json['email'] ?? '',
      level: json['level'] ?? 1,
      score: json['score'],
      completedAt: json['completed_at'] != null ? DateTime.parse(json['completed_at']) : null,
    );
  }
}
