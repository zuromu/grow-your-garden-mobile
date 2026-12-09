import 'package:flutter_test/flutter_test.dart';
import 'package:grow_your_garden_mobile/models/question.dart';
import 'package:grow_your_garden_mobile/providers/auth_provider.dart';
import 'package:grow_your_garden_mobile/screens/question_thread_page.dart';
import 'package:grow_your_garden_mobile/services/community_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

final question = Question.fromJson({
  'id': 7,
  'title': 'Why are my tomato leaves curling?',
  'body': 'They curl inward.',
  'author_name': 'Gavrila Sarah',
  'author_initials': 'GS',
  'author_picture': '',
  'plant': null,
  'plant_name': null,
  'created_at': '2026-12-01T10:00:00Z',
  'answer_count': 0,
  'vote_count': 3,
  'is_voted': false,
  'can_edit': false,
  'can_delete': false,
});

void main() {
  testWidgets('the round back button closes the thread and returns the question', (tester) async {
    final service = CommunityService(
      client: MockClient((request) async => http.Response('[]', 200, headers: {'content-type': 'application/json'})),
    );
    Object? result;
    await tester.pumpWidget(ChangeNotifierProvider(
      create: (_) => AuthProvider(),
      child: MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async => result = await Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => QuestionThreadPage(question: question, service: service)),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Be the first to answer'), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('open'), findsOneWidget);
    expect(result, isA<Question>());
  });
}
