import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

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

class Question {
  const Question({
    required this.id,
    required this.title,
    required this.body,
    required this.authorName,
    required this.authorInitials,
    required this.authorPicture,
    required this.plantName,
    required this.createdAt,
    required this.answerCount,
    required this.voteCount,
    required this.isVoted,
  });

  final int id;
  final String title;
  final String body;
  final String authorName;
  final String authorInitials;
  final String authorPicture; // "" when the user has no picture
  final String? plantName; // null when the question has no plant
  final DateTime createdAt;
  final int answerCount;
  final int voteCount;
  final bool isVoted;
}

// The first two are copied from your API. The other two are made up
// so that the three sorts give visibly different orders.
final _questions = [
  Question(
    id: 77,
    title: 'test',
    body: 'ete',
    authorName: 'dummyaccount',
    authorInitials: 'D',
    authorPicture: '',
    plantName: null,
    createdAt: DateTime.parse('2026-11-23T14:28:39+07:00'),
    answerCount: 0,
    voteCount: 0,
    isVoted: false,
  ),
  Question(
    id: 73,
    title: 'How to cook corn?',
    body: 'I want to eat my corn',
    authorName: 'dummyaccountz',
    authorInitials: 'D',
    authorPicture: '',
    plantName: 'Corn',
    createdAt: DateTime.parse('2026-11-04T14:49:17+07:00'),
    answerCount: 2,
    voteCount: 1,
    isVoted: false,
  ),
  Question(
    id: 70,
    title: 'Why are my tomato leaves curling inward?',
    body: 'The new leaves on my balcony tomatoes started curling this week and I am not sure on what to do. I feel like I have given it enough water. Could it be the sun?',
    authorName: 'dummyaccountx',
    authorInitials: 'D',
    authorPicture: '',
    plantName: 'Cherry tomato',
    createdAt: DateTime.parse('2026-11-10T09:00:00+07:00'),
    answerCount: 8,
    voteCount: 42,
    isVoted: false,
  ),
  Question(
    id: 71,
    title: 'How often should I water basil?',
    body: 'Mine wilts by the afternoon even though I water in the morning.',
    authorName: 'dummyaccountz',
    authorInitials: 'D',
    authorPicture: '',
    plantName: 'Basil',
    createdAt: DateTime.parse('2026-11-15T18:30:00+07:00'),
    answerCount: 3,
    voteCount: 1,
    isVoted: false,
  ),
];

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

  List<Question> get _sorted {
    // Copy first, so sorting doesn't reorder the original list.
    final list = [..._questions];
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

  @override
  Widget build(BuildContext context) {
    final questions = _sorted;
    return Scaffold(
      appBar: AppBar(title: const Text('Community')),
      body: Column(
        children: [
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
            child: ListView.builder(
              // Extra bottom space so the button doesn't cover the last card
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              itemCount: questions.length,
              itemBuilder: (context, i) => QuestionCard(question: questions[i]),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {},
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
