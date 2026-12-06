import 'package:material_ui/material_ui.dart';

class Question {
  const Question(this.title, this.body, this.votes);

  final String title;
  final String body;
  final int votes;
}

const _questions = [
  Question(
    'Why are my tomato leaves curling inward?',
    'The new leaves on my balcony tomatoes started curling this week.',
    42,
  ),
  Question(
    'How often should I water basil in the dry season?',
    'Mine wilts by the afternoon even though I water in the morning.',
    17,
  ),
  Question(
    'Best mulch for balcony pots?',
    'Looking for something that does not blow away in the wind.',
    9,
  ),
];

class CommunityPage extends StatelessWidget {
  const CommunityPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Community')),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _questions.length,
        itemBuilder: (context, i) => QuestionCard(question: _questions[i]),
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
        leading: Text('${question.votes}'),
        title: Text(question.title),
        subtitle: Text(question.body),
      ),
    );
  }
}
