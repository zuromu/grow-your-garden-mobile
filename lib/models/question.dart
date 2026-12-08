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
    required this.canEdit,
    required this.canDelete,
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

  @JsonKey(includeToJson: false)
  final bool canEdit;
  @JsonKey(includeToJson: false)
  final bool canDelete;

  // Makes a copy with a few fields changed, since every field is final
  Question copyWith({int? voteCount, bool? isVoted, int? answerCount}) =>
      Question(
        id: id,
        title: title,
        body: body,
        authorName: authorName,
        authorInitials: authorInitials,
        authorPicture: authorPicture,
        plantId: plantId,
        plantName: plantName,
        createdAt: createdAt,
        answerCount: answerCount ?? this.answerCount,
        voteCount: voteCount ?? this.voteCount,
        isVoted: isVoted ?? this.isVoted,
        canEdit: canEdit,
        canDelete: canDelete,
      );

  Map<String, dynamic> toJson() => _$QuestionToJson(this);
}
