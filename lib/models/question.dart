import 'package:json_annotation/json_annotation.dart';

part 'question.g.dart';

@JsonSerializable(fieldRename: FieldRename.snake)
class Question {
  const Question({
    required this.id,
    required this.title,
    required this.body,
    required this.authorName,
    required this.authorInitials,
    required this.authorPicture,
    required this.plantId,
    required this.plantName,
    required this.createdAt,
    required this.answerCount,
    required this.voteCount,
    required this.isVoted,
  });

  factory Question.fromJson(Map<String, dynamic> json) =>
      _$QuestionFromJson(json);

  @JsonKey(includeToJson: false)
  final int id;
  final String title;
  final String body;

  @JsonKey(includeToJson: false)
  final String authorName;
  @JsonKey(includeToJson: false)
  final String authorInitials;
  @JsonKey(includeToJson: false)
  final String authorPicture; // "" when the user has no picture

  @JsonKey(name: 'plant')
  final int? plantId;
  @JsonKey(includeToJson: false)
  final String? plantName; // null when the question has no plant

  @JsonKey(includeToJson: false)
  final DateTime createdAt;
  @JsonKey(includeToJson: false)
  final int answerCount;
  @JsonKey(includeToJson: false)
  final int voteCount;
  @JsonKey(includeToJson: false)
  final bool isVoted;

  Map<String, dynamic> toJson() => _$QuestionToJson(this);
}
