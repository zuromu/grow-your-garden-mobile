import 'package:json_annotation/json_annotation.dart';

part 'answer.g.dart';

// Only reading for now, so no toJson. Posting an answer (7c) sends just the body.
@JsonSerializable(fieldRename: FieldRename.snake, createToJson: false)
class Answer {
  const Answer({
    required this.id,
    required this.body,
    required this.authorName,
    required this.authorInitials,
    required this.authorPicture,
    required this.createdAt,
    required this.voteCount,
    required this.isVoted,
    required this.canEdit,
    required this.canDelete,
  });

  factory Answer.fromJson(Map<String, dynamic> json) => _$AnswerFromJson(json);

  final int id;
  final String body;
  final String authorName;
  final String authorInitials;
  final String authorPicture; // "" when the user has no picture
  final DateTime createdAt;
  final int voteCount;
  final bool isVoted;
  final bool canEdit;
  final bool canDelete;

  // Same idea as Question.copyWith, for the optimistic vote in 7b
  Answer copyWith({int? voteCount, bool? isVoted}) => Answer(
    id: id,
    body: body,
    authorName: authorName,
    authorInitials: authorInitials,
    authorPicture: authorPicture,
    createdAt: createdAt,
    voteCount: voteCount ?? this.voteCount,
    isVoted: isVoted ?? this.isVoted,
    canEdit: canEdit,
    canDelete: canDelete,
  );
}
