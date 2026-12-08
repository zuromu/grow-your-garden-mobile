import 'package:material_ui/material_ui.dart';

import '../models/answer.dart';
import '../models/question.dart';
import '../services/community_service.dart';
import '../theme/app_theme.dart';
import 'community_page.dart' show timeAgo;
import 'events_page.dart' show MessageBox;

/// One question with its answers. Read-only for now (voting is 7b, answering is 7c).
class QuestionThreadPage extends StatefulWidget {
  const QuestionThreadPage({
    super.key,
    required this.question,
    required this.service,
  });

  final Question question;
  final CommunityService service;

  @override
  State<QuestionThreadPage> createState() => _QuestionThreadPageState();
}

class _QuestionThreadPageState extends State<QuestionThreadPage> {
  static const _filters = {'most_helpful': 'Most helpful', 'newest': 'Newest'};

  String _filter = 'most_helpful';
  List<Answer> _answers = [];
  bool _loading = true;
  Object? _error;
  // Counts requests, so an old slow answer can't overwrite a newer one
  int _request = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final request = ++_request;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await widget.service.getAnswers(
        widget.question.id,
        filter: _filter,
      );
      if (!mounted || request != _request) return;
      setState(() {
        _answers = data;
        _loading = false;
      });
    } catch (e) {
      if (!mounted || request != _request) return;
      setState(() {
        _error = e;
        _loading = false;
      });
    }
  }

  void _setFilter(String value) {
    _filter = value;
    _load();
  }

  Widget _answerSection() {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.all(32),
        child: Center(child: CircularProgressIndicator(color: AppColors.brand)),
      );
    }
    if (_error != null) {
      return MessageBox(
        icon: Icons.close,
        title: "Couldn't load answers",
        message: _error.toString(),
        buttonLabel: 'Try again',
        onPressed: _load,
      );
    }
    if (_answers.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 32),
        child: Column(
          children: [
            Text(
              'No answers yet',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
              ),
            ),
            SizedBox(height: 4),
            Text(
              'Someone who grows the same plant usually answers within a day.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.inkSoft),
            ),
          ],
        ),
      );
    }
    return Column(
      children: [for (final answer in _answers) _AnswerCard(answer: answer)],
    );
  }

  @override
  Widget build(BuildContext context) {
    final q = widget.question;
    final count = q.answerCount;
    final countText = count == 1 ? '1 answer' : '$count answers';
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Question',
          style: TextStyle(
            fontFamily: bodyFont,
            fontSize: 17,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 12,
                          backgroundColor: AppColors.brandSoft,
                          child: Text(
                            q.authorInitials,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: AppColors.ink,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${q.authorName} asked · ${timeAgo(q.createdAt)} ago',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.inkSoft,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      q.title,
                      style: const TextStyle(
                        fontFamily: titleFont,
                        fontSize: 28,
                        height: 1.2,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      q.body,
                      style: const TextStyle(
                        color: AppColors.inkSoft,
                        height: 1.5,
                      ),
                    ),
                    if (q.plantName != null) ...[
                      const SizedBox(height: 12),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1B9BB),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            q.plantName!,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.ink,
                            ),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        // Read-only for now, same look as the list card
                        Container(
                          width: 44,
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            color: q.isVoted ? AppColors.brand : Colors.white,
                            border: Border.all(color: AppColors.line),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            children: [
                              Icon(
                                Icons.arrow_upward,
                                size: 18,
                                color: q.isVoted ? Colors.white : AppColors.ink,
                              ),
                              Text(
                                '${q.voteCount}',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: q.isVoted
                                      ? Colors.white
                                      : AppColors.ink,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          countText,
                          style: const TextStyle(color: AppColors.inkSoft),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              countText,
              style: const TextStyle(
                fontFamily: titleFont,
                fontSize: 22,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final entry in _filters.entries)
                  ChoiceChip(
                    label: Text(entry.value),
                    selected: _filter == entry.key,
                    onSelected: (_) => _setFilter(entry.key),
                    showCheckmark: false,
                    backgroundColor: Colors.white,
                    selectedColor: AppColors.brand,
                    shape: const StadiumBorder(),
                    side: const BorderSide(color: AppColors.line),
                    labelStyle: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: _filter == entry.key
                          ? Colors.white
                          : AppColors.ink,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            _answerSection(),
          ],
        ),
      ),
    );
  }
}

class _AnswerCard extends StatelessWidget {
  const _AnswerCard({required this.answer});

  final Answer answer;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 12,
                  backgroundColor: AppColors.brandSoft,
                  child: Text(
                    answer.authorInitials,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    answer.authorName,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                ),
                Text(
                  '${timeAgo(answer.createdAt)} ago',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.inkSoft,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              answer.body,
              style: const TextStyle(color: AppColors.ink, height: 1.4),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(
                  answer.isVoted ? Icons.favorite : Icons.favorite_border,
                  size: 18,
                  color: answer.isVoted ? AppColors.brand : AppColors.inkSoft,
                ),
                const SizedBox(width: 6),
                Text(
                  'Helpful · ${answer.voteCount}',
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.inkSoft,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
