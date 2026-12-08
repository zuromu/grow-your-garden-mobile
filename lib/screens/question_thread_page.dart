import 'package:material_ui/material_ui.dart';

import '../models/answer.dart';
import '../models/question.dart';
import '../services/community_service.dart';
import '../theme/app_theme.dart';
import '../providers/auth_provider.dart';
import '../services/event_service.dart' show ApiException;
import 'event_detail_page.dart' show showLoginSheet;
import 'community_page.dart' show timeAgo;
import 'events_page.dart' show MessageBox;
import 'question_form_page.dart';

import 'package:provider/provider.dart';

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
  // The page's own copy of the question, so its vote box can change
  late Question _question = widget.question;
  bool _questionVoting = false;
  // Ids of answers whose vote request is still running
  final _answerVoting = <int>{};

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

  void _toast(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void _replaceAnswer(Answer updated) {
    setState(() {
      _answers = [for (final a in _answers) a.id == updated.id ? updated : a];
    });
  }

  Future<void> _voteQuestion() async {
    if (context.read<AuthProvider>().token == null) {
      showLoginSheet(context, 'Log in to vote');
      return;
    }
    // A toggle cancels itself if sent twice, so ignore taps while one is running
    if (_questionVoting) return;
    _questionVoting = true;

    final before = _question;
    setState(() {
      _question = before.copyWith(
        isVoted: !before.isVoted,
        voteCount: before.voteCount + (before.isVoted ? -1 : 1),
      );
    });
    try {
      final result = await widget.service.voteQuestion(before.id);
      if (!mounted) return;
      setState(() {
        _question = before.copyWith(
          isVoted: result.voted,
          voteCount: result.voteCount,
        );
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _question = before); // undo
      _toast(error.message);
    } finally {
      _questionVoting = false;
    }
  }

  Future<void> _voteAnswer(Answer answer) async {
    if (context.read<AuthProvider>().token == null) {
      showLoginSheet(context, 'Log in to vote');
      return;
    }
    if (!_answerVoting.add(answer.id)) return;

    _replaceAnswer(
      answer.copyWith(
        isVoted: !answer.isVoted,
        voteCount: answer.voteCount + (answer.isVoted ? -1 : 1),
      ),
    );
    try {
      final result = await widget.service.voteAnswer(answer.id);
      if (!mounted) return;
      _replaceAnswer(
        answer.copyWith(isVoted: result.voted, voteCount: result.voteCount),
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      _replaceAnswer(answer); // undo
      _toast(error.message);
    } finally {
      _answerVoting.remove(answer.id);
    }
  }

  Future<void> _write() async {
    // Guests never reach the sheet
    if (context.read<AuthProvider>().token == null) {
      showLoginSheet(context, 'Log in to answer');
      return;
    }
    final answer = await showModalBottomSheet<Answer>(
      context: context,
      isScrollControlled: true, // lets the sheet rise above the keyboard
      showDragHandle: true,
      builder: (_) =>
          _AnswerSheet(service: widget.service, questionId: _question.id),
    );
    if (answer == null || !mounted) return;
    setState(() {
      // New answers have 0 votes: last under Most helpful, first under Newest
      _answers = _filter == 'newest'
          ? [answer, ..._answers]
          : [..._answers, answer];
      _question = _question.copyWith(answerCount: _question.answerCount + 1);
    });
    _toast('Answer posted. Thanks for helping a fellow gardener!');
  }

  Future<void> _edit() async {
    final saved = await Navigator.push<Question>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            QuestionFormPage(service: widget.service, question: _question),
      ),
    );
    if (saved == null || !mounted) return;
    setState(() => _question = saved);
    _toast('Changes saved');
  }

  Future<void> _delete() async {
    final q = _question;
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete your question?'),
        content: Text(
          q.answerCount > 0
              ? "It will be removed from the community, and its ${q.answerCount} "
                    "answers will be deleted too. This can't be undone."
              : "It will be removed from the community. This can't be undone.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    try {
      await widget.service.deleteQuestion(q.id);
      if (!mounted) return;
      Navigator.pop(context, 'deleted'); // the list removes the card
    } on ApiException catch (error) {
      if (mounted) _toast(error.message);
    }
  }

  Future<void> _editAnswer(Answer answer) async {
    final saved = await showModalBottomSheet<Answer>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _AnswerSheet(
        service: widget.service,
        questionId: _question.id,
        answer: answer,
      ),
    );
    if (saved == null || !mounted) return;
    _replaceAnswer(saved);
    _toast('Changes saved');
  }

  Future<void> _deleteAnswer(Answer answer) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this answer?'),
        content: const Text(
          "It will be removed from the thread. This can't be undone.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    try {
      await widget.service.deleteAnswer(answer.id);
      if (!mounted) return;
      setState(() {
        _answers = [
          for (final a in _answers)
            if (a.id != answer.id) a,
        ];
        _question = _question.copyWith(answerCount: _question.answerCount - 1);
      });
      _toast('Answer deleted');
    } on ApiException catch (error) {
      if (mounted) _toast(error.message);
    }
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
      children: [
        for (final answer in _answers)
          _AnswerCard(
            answer: answer,
            onVote: () => _voteAnswer(answer),
            onEdit: () => _editAnswer(answer),
            onDelete: () => _deleteAnswer(answer),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final loggedIn = context.watch<AuthProvider>().token != null;
    final q = _question;
    final count = q.answerCount;
    final countText = count == 1 ? '1 answer' : '$count answers';
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        Navigator.pop(context, _question);
      },
      child: Scaffold(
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
                          InkWell(
                            onTap: _voteQuestion,
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              width: 44,
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              decoration: BoxDecoration(
                                color: q.isVoted
                                    ? AppColors.brand
                                    : AppColors.page,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Column(
                                children: [
                                  Icon(
                                    Icons.arrow_upward,
                                    size: 18,
                                    color: q.isVoted
                                        ? Colors.white
                                        : AppColors.ink,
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
              if (q.canEdit || q.canDelete) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFBF0B2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'You asked this',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Only you see this. You can edit or delete it unless someone answers.',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.inkSoft,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          if (q.canEdit)
                            Expanded(
                              child: OutlinedButton(
                                onPressed: _edit,
                                child: const Text('Edit question'),
                              ),
                            ),
                          if (q.canEdit && q.canDelete)
                            const SizedBox(width: 12),
                          if (q.canDelete)
                            Expanded(
                              child: FilledButton(
                                onPressed: _delete,
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppColors.danger,
                                ),
                                child: const Text('Delete'),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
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
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: loggedIn
                // Looks like a text field, but opens the sheet when tapped
                ? InkWell(
                    onTap: _write,
                    borderRadius: BorderRadius.circular(999),
                    child: Container(
                      height: 48,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: AppColors.brandTint,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Row(
                        children: [
                          Icon(
                            Icons.edit_outlined,
                            size: 20,
                            color: AppColors.inkSoft,
                          ),
                          SizedBox(width: 12),
                          Text(
                            'Write an answer...',
                            style: TextStyle(color: AppColors.inkSoft),
                          ),
                        ],
                      ),
                    ),
                  )
                : FilledButton(
                    onPressed: _write, // shows the "Log in to answer" sheet
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.brand,
                      minimumSize: const Size.fromHeight(48),
                    ),
                    child: const Text('Log in to answer'),
                  ),
          ),
        ),
      ),
    );
  }
}

class _AnswerCard extends StatelessWidget {
  const _AnswerCard({
    required this.answer,
    required this.onVote,
    required this.onEdit,
    required this.onDelete,
  });

  final Answer answer;
  final VoidCallback onVote;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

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
                if (answer.canEdit || answer.canDelete)
                  PopupMenuButton<String>(
                    padding: EdgeInsets.zero,
                    icon: const Icon(
                      Icons.more_vert,
                      size: 20,
                      color: AppColors.inkSoft,
                    ),
                    onSelected: (value) =>
                        value == 'edit' ? onEdit() : onDelete(),
                    itemBuilder: (_) => [
                      if (answer.canEdit)
                        const PopupMenuItem(value: 'edit', child: Text('Edit')),
                      if (answer.canDelete)
                        const PopupMenuItem(
                          value: 'delete',
                          child: Text(
                            'Delete',
                            style: TextStyle(color: AppColors.danger),
                          ),
                        ),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              answer.body,
              style: const TextStyle(color: AppColors.ink, height: 1.4),
            ),
            const SizedBox(height: 8),
            InkWell(
              onTap: onVote,
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      answer.isVoted ? Icons.favorite : Icons.favorite_border,
                      size: 18,
                      color: answer.isVoted
                          ? AppColors.brand
                          : AppColors.inkSoft,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Helpful · ${answer.voteCount}',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: answer.isVoted
                            ? FontWeight.w800
                            : FontWeight.w400,
                        color: answer.isVoted
                            ? AppColors.brand
                            : AppColors.inkSoft,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The "Your answer" sheet. Pops with the new Answer when it is posted.
class _AnswerSheet extends StatefulWidget {
  const _AnswerSheet({
    required this.service,
    required this.questionId,
    this.answer,
  });

  final CommunityService service;
  final int questionId;
  final Answer? answer; // null = writing, set = editing

  @override
  State<_AnswerSheet> createState() => _AnswerSheetState();
}

class _AnswerSheetState extends State<_AnswerSheet> {
  final _controller = TextEditingController();
  bool _busy = false;
  String? _error;

  bool get _editing => widget.answer != null;

  @override
  void initState() {
    super.initState();
    _controller.text = widget.answer?.body ?? '';
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final text = _controller.text.trim();
    if (text.isEmpty) {
      setState(() => _error = 'Write something before posting.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final answer = _editing
          ? await widget.service.updateAnswer(widget.answer!.id, text)
          : await widget.service.createAnswer(widget.questionId, text);
      if (!mounted) return;
      Navigator.pop(context, answer);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = error.fieldErrors['body'] ?? error.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      // viewInsets.bottom is the keyboard height, so the sheet rises above it
      padding: EdgeInsets.fromLTRB(
        16,
        0,
        16,
        16 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Your answer',
            style: TextStyle(
              fontFamily: titleFont,
              fontSize: 24,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            enabled: !_busy,
            autofocus: true,
            minLines: 3,
            maxLines: 6,
            decoration: InputDecoration(
              hintText: 'Share what worked for you. Be kind, we all started somewhere.',
              errorText: _error,
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _busy ? null : _submit,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.brand,
              minimumSize: const Size.fromHeight(48),
            ),
            child: _busy
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text('Post answer'),
          ),
        ],
      ),
    );
  }
}
