// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'answer.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Answer _$AnswerFromJson(Map<String, dynamic> json) => Answer(
  id: (json['id'] as num).toInt(),
  body: json['body'] as String,
  authorName: json['author_name'] as String,
  authorInitials: json['author_initials'] as String,
  authorPicture: json['author_picture'] as String,
  createdAt: DateTime.parse(json['created_at'] as String),
  voteCount: (json['vote_count'] as num).toInt(),
  isVoted: json['is_voted'] as bool,
  canEdit: json['can_edit'] as bool,
  canDelete: json['can_delete'] as bool,
);
