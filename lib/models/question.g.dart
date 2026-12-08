// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'question.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Question _$QuestionFromJson(Map<String, dynamic> json) => Question(
  id: (json['id'] as num).toInt(),
  title: json['title'] as String,
  body: json['body'] as String,
  authorName: json['author_name'] as String,
  authorInitials: json['author_initials'] as String,
  authorPicture: json['author_picture'] as String,
  plantId: (json['plant'] as num?)?.toInt(),
  plantName: json['plant_name'] as String?,
  createdAt: DateTime.parse(json['created_at'] as String),
  answerCount: (json['answer_count'] as num).toInt(),
  voteCount: (json['vote_count'] as num).toInt(),
  isVoted: json['is_voted'] as bool,
  canEdit: json['can_edit'] as bool,
  canDelete: json['can_delete'] as bool,
);

Map<String, dynamic> _$QuestionToJson(Question instance) => <String, dynamic>{
  'title': instance.title,
  'body': instance.body,
  'plant': instance.plantId,
};
