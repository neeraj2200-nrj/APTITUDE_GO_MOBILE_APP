class CategoryModel {
  final int id;
  final String name;
  final String slug;
  final String description;
  final int questionCount;

  CategoryModel({
    required this.id,
    required this.name,
    required this.slug,
    required this.description,
    required this.questionCount,
  });

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    return CategoryModel(
      id: json['id'] ?? 0,
      name: json['name'] ?? '',
      slug: json['slug'] ?? '',
      description: json['description'] ?? '',
      questionCount: json['question_count'] ?? 0,
    );
  }
}
