class OptionModel {
  final int id;
  final String text;

  OptionModel({
    required this.id,
    required this.text,
  });

  factory OptionModel.fromJson(Map<dynamic, dynamic> json) {
    return OptionModel(
      id: json['id'] ?? 0,
      text: json['text'] ?? '',
    );
  }
}

class QuestionModel {
  final int id;
  final int index;
  final String text;
  final String questionType;
  final String difficulty;
  final int timeLimit;
  final List<OptionModel> options;
  final bool isCoding;

  QuestionModel({
    required this.id,
    required this.index,
    required this.text,
    required this.questionType,
    required this.difficulty,
    required this.timeLimit,
    required this.options,
    required this.isCoding,
  });

  factory QuestionModel.fromJson(Map<String, dynamic> json) {
    var optsJson = json['options'] as List? ?? [];
    List<OptionModel> optsList = optsJson.map((e) => OptionModel.fromJson(e as Map)).toList();

    return QuestionModel(
      id: json['id'] ?? 0,
      index: json['index'] ?? 0,
      text: json['text'] ?? '',
      questionType: json['question_type'] ?? 'MCQ',
      difficulty: json['difficulty'] ?? 'MEDIUM',
      timeLimit: json['time_limit'] ?? 60,
      options: optsList,
      isCoding: json['is_coding'] ?? false,
    );
  }
}

class TestResultDetail {
  final int questionId;
  final String questionText;
  final bool isCoding;
  final String userCode;
  final int? selectedOptionId;
  final String? selectedOptionText;
  final int? correctOptionId;
  final String? correctOptionText;
  final bool isCorrect;
  final String explanation;

  TestResultDetail({
    required this.questionId,
    required this.questionText,
    required this.isCoding,
    required this.userCode,
    this.selectedOptionId,
    this.selectedOptionText,
    this.correctOptionId,
    this.correctOptionText,
    required this.isCorrect,
    required this.explanation,
  });

  factory TestResultDetail.fromJson(Map<String, dynamic> json) {
    return TestResultDetail(
      questionId: json['question_id'] ?? 0,
      questionText: json['question_text'] ?? '',
      isCoding: json['is_coding'] ?? false,
      userCode: json['user_code'] ?? '',
      selectedOptionId: json['selected_option_id'],
      selectedOptionText: json['selected_option_text'],
      correctOptionId: json['correct_option_id'],
      correctOptionText: json['correct_option_text'],
      isCorrect: json['is_correct'] ?? false,
      explanation: json['explanation'] ?? '',
    );
  }
}

class TestResultSummary {
  final bool success;
  final int score;
  final int total;
  final int coinsEarned;
  final int expEarned;
  final bool leveledUp;
  final int newLevel;
  final List<TestResultDetail> results;

  TestResultSummary({
    required this.success,
    required this.score,
    required this.total,
    required this.coinsEarned,
    required this.expEarned,
    required this.leveledUp,
    required this.newLevel,
    required this.results,
  });

  factory TestResultSummary.fromJson(Map<String, dynamic> json) {
    var resJson = json['results'] as List? ?? [];
    List<TestResultDetail> resList = resJson.map((e) => TestResultDetail.fromJson(e)).toList();

    return TestResultSummary(
      success: json['success'] ?? false,
      score: json['score'] ?? 0,
      total: json['total'] ?? 0,
      coinsEarned: json['coins_earned'] ?? 0,
      expEarned: json['exp_earned'] ?? 0,
      leveledUp: json['leveled_up'] ?? false,
      newLevel: json['new_level'] ?? 1,
      results: resList,
    );
  }
}
