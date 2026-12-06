import 'package:material_ui/material_ui.dart';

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
    body: 'The new leaves on my balcony tomatoes started curling this week.',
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
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              spacing: 8,
              children: [
                for (final option in QuestionSort.values)
                  ChoiceChip(
                    label: Text(option.label),
                    selected: _sort == option,
                    onSelected: (_) => setState(() => _sort = option),
                  ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: questions.length,
              itemBuilder: (context, i) => QuestionCard(question: questions[i]),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {},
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
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Text('${question.voteCount}'),
        title: Text(question.title),
        subtitle: Text(question.body),
      ),
    );
  }
}
