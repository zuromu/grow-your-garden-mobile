import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/question.dart';
import '../providers/auth_provider.dart';
import '../services/community_service.dart';
import '../theme/app_theme.dart';
import 'events_page.dart' show MessageBox;

// Colors from the Figma that aren't in AppColors yet.
const _tagPink = Color(0xFFF1B9BB);
const _noAnswerYellow = Color(0xFFFBF0B2);

/// "2 hr", "3 d", "1 mo" like the Figma cards.
String timeAgo(DateTime time) {
  final diff = DateTime.now().difference(time);
  if (diff.inDays >= 30) return '${diff.inDays ~/ 30} mo';
  if (diff.inDays >= 1) return '${diff.inDays} d';
  if (diff.inHours >= 1) return '${diff.inHours} hr';
  return '${diff.inMinutes} min';
}

enum QuestionSort {
  latest('Latest'),
  popular('Popular'),
  unpopular('Unpopular');

  const QuestionSort(this.label);
  final String label;
}

class CommunityPage extends StatefulWidget {
  const CommunityPage({super.key});

  @override
  State<CommunityPage> createState() => _CommunityPageState();
}

class _CommunityPageState extends State<CommunityPage> {
  // The one piece of state on this page: which chip is selected.
  QuestionSort _sort = QuestionSort.latest;
  late Future<List<Question>> _future;

  final _searchController = TextEditingController();
  Timer? _searchTimer;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _future = _fetch();
  }

  @override
  void dispose() {
    _searchTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<List<Question>> _fetch() =>
      CommunityService(token: context.read<AuthProvider>().token)
          .getQuestions(query: _query);

  void _onSearchChanged(String text) {
    _searchTimer?.cancel();
    _searchTimer = Timer(const Duration(milliseconds: 300), () {
      _query = text.trim();
      _reload();
    });
  }

  void _clearSearch() {
    _searchTimer?.cancel();
    _searchController.clear();
    _query = '';
    _reload();
  }

  void _reload() {
    setState(() {
      _future = _fetch();
    });
  }

  // Placeholder: the ask-a-question flow arrives in step 6
  void _ask() {}

  // RefreshIndicator wants a Future that finishes when loading is done
  Future<void> _refresh() async {
    _reload();
    try {
      await _future;
    } catch (_) {
      // The FutureBuilder shows the error, nothing to do here
    }
  }

  List<Question> _sorted(List<Question> source) {
    // Copy first, so sorting doesn't reorder the original list.
    final list = [...source];
    switch (_sort) {
      case QuestionSort.latest:
        list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      case QuestionSort.popular:
        list.sort((a, b) {
          final byVotes = b.voteCount.compareTo(a.voteCount);
          return byVotes != 0 ? byVotes : b.createdAt.compareTo(a.createdAt);
        });
      case QuestionSort.unpopular:
        list.sort((a, b) {
          final byVotes = a.voteCount.compareTo(b.voteCount);
          return byVotes != 0 ? byVotes : b.createdAt.compareTo(a.createdAt);
        });
    }
    return list;
  }

  // Full-width, pull-to-refresh wrapper for the error and empty states
  Widget _message(MessageBox box) => RefreshIndicator(
    onRefresh: _refresh,
    child: ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [box],
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Community')),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Search questions or plants...',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: AppColors.brandTint,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(999),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Wrap(
              spacing: 8,
              children: [
                for (final option in QuestionSort.values)
                  ChoiceChip(
                    label: Text(option.label),
                    selected: _sort == option,
                    onSelected: (_) => setState(() => _sort = option),
                    showCheckmark: false,
                    backgroundColor: Colors.white,
                    selectedColor: AppColors.brand,
                    shape: const StadiumBorder(),
                    side: const BorderSide(color: AppColors.line),
                    labelStyle: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: _sort == option ? Colors.white : AppColors.ink,
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: FutureBuilder<List<Question>>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(
                    child: CircularProgressIndicator(color: AppColors.brand),
                  );
                }
                if (snapshot.hasError) {
                  return _message(
                    MessageBox(
                      icon: Icons.close,
                      title: "Couldn't load questions",
                      message: snapshot.error.toString(),
                      buttonLabel: 'Try again',
                      onPressed: _reload,
                    ),
                  );
                }

                final data = snapshot.data!;
                if (data.isEmpty) {
                  if (_query.isNotEmpty) {
                    return _message(
                      MessageBox(
                        icon: Icons.search,
                        title: 'No questions found',
                        message:
                            'No questions match "$_query". Try another word or plant name.',
                        buttonLabel: 'Clear search',
                        onPressed: _clearSearch,
                      ),
                    );
                  }
                  return _message(
                    MessageBox(
                      icon: Icons.forum_outlined,
                      title: 'No questions yet',
                      message: 'Be the first to ask the community something about your plants.',
                      buttonLabel: 'Ask a question',
                      onPressed: _ask,
                    ),
                  );
                }

                final questions = _sorted(data);
                return RefreshIndicator(
                  onRefresh: _refresh,
                  child: ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                    itemCount: questions.length,
                    itemBuilder: (context, i) =>
                        QuestionCard(question: questions[i]),
                  ),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _ask,
        backgroundColor: AppColors.brand,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Ask a question'),
      ),
    );
  }
}

class QuestionCard extends StatelessWidget {
  const QuestionCard({super.key, required this.question});

  final Question question;

  @override
  Widget build(BuildContext context) {
    final answers = question.answerCount;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Vote column
            Container(
              width: 44,
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.page,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.arrow_upward,
                    size: 18,
                    color: AppColors.ink,
                  ),
                  Text(
                    '${question.voteCount}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    question.title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    question.body,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.inkSoft,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      if (question.plantName != null)
                        _Pill(text: question.plantName!, color: _tagPink),
                      _Pill(
                        text: answers == 0
                            ? 'No answers yet'
                            : answers == 1
                            ? '1 answer'
                            : '$answers answers',
                        color: answers == 0
                            ? _noAnswerYellow
                            : AppColors.brandTint,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 10,
                        backgroundColor: AppColors.brandSoft,
                        child: Text(
                          question.authorInitials,
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: AppColors.ink,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${question.authorName} · ${timeAgo(question.createdAt)}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.inkSoft,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: AppColors.ink,
        ),
      ),
    );
  }
}
