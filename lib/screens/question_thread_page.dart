import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/answer.dart';
import '../models/question.dart';
import '../services/community_service.dart';
import '../theme/app_theme.dart';
import '../providers/auth_provider.dart';
import '../services/event_service.dart' show ApiException, EventService;
import 'event_detail_page.dart' show showLoginSheet;
import 'community_page.dart' show timeAgo, GardenerAvatar;
import '../widgets/circle_icon_button.dart';
import '../widgets/segmented_pills.dart';
import '../widgets/state_message.dart';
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

  Future<void> _share() async {
    await Clipboard.setData(ClipboardData(
        text: '${EventService.baseUrl}/community/show_question/${_question.id}/'));
    if (mounted) _toast('Link copied. Anyone with it can open this question.');
  }

  Widget _answerSection() {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.all(32),
        child: Center(child: CircularProgressIndicator(color: AppColors.brand)),
      );
    }
    if (_error != null) {
      return StateMessage(
        error: true,
        icon: Icons.cloud_off_outlined,
        title: "Couldn't load answers",
        message: _error is ApiException
            ? (_error as ApiException).message
            : 'Check your connection and try again.',
        buttonLabel: 'Try again',
        onPressed: _load,
      );
    }
    if (_answers.isEmpty) {
      return const StateMessage(
        icon: Icons.forum_outlined,
        title: 'Be the first to answer',
        message: 'Share what worked for you. Be kind, we all started somewhere.',
      );
    }
    // The best answer stands out when sorted by most helpful (Figma 997:9926)
    final top = _filter == 'most_helpful' && _answers.first.voteCount > 0 ? _answers.first.id : null;
    return Column(
      children: [
        for (final answer in _answers)
          _AnswerCard(
            answer: answer,
            top: answer.id == top,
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
    final filterKeys = _filters.keys.toList();
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        Navigator.pop(context, _question);
      },
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          leadingWidth: 56,
          titleSpacing: 12,
          leading: Padding(
            padding: const EdgeInsets.only(left: 16),
            child: CircleIconButton(
              icon: Icons.chevron_left,
              tooltip: 'Back',
              onPressed: () => Navigator.maybePop(context),
            ),
          ),
          title: const Text(
            'Question',
            style: TextStyle(fontFamily: bodyFont, fontSize: 17, fontWeight: FontWeight.w700),
          ),
          actions: [
            CircleIconButton(icon: Icons.ios_share, tooltip: 'Copy link', onPressed: _share),
            const SizedBox(width: 16),
          ],
        ),
        body: RefreshIndicator(
          onRefresh: _load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 48),
            children: [
              Row(
                children: [
                  GardenerAvatar(
                    name: q.authorName,
                    initials: q.authorInitials,
                    picture: q.authorPicture,
                    size: 32,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${q.canEdit || q.canDelete ? 'You' : q.authorName} asked · ${timeAgo(q.createdAt)} ago',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.inkSoft),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                q.title,
                style: const TextStyle(fontFamily: titleFont, fontSize: 24, height: 30 / 24, color: AppColors.ink),
              ),
              if (q.body.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  q.body,
                  style: const TextStyle(fontSize: 16, height: 1.5, color: AppColors.inkSoft),
                ),
              ],
              if (q.plantName != null) ...[
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFB8B9),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      q.plantName!,
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.ink),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  _VotePill(
                    voted: q.isVoted,
                    label: '${q.voteCount}',
                    icon: Icons.arrow_upward,
                    outlined: true,
                    onTap: _voteQuestion,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    countText,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.inkSoft),
                  ),
                ],
              ),
              if (q.canEdit || q.canDelete) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF5E5A8),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'You asked this',
                        style: TextStyle(fontSize: 17, height: 22 / 17, fontWeight: FontWeight.w700, color: AppColors.ink),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Only you see this. You can edit or delete it unless someone answers.',
                        style: TextStyle(fontSize: 14, height: 20 / 14, color: AppColors.ink),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          if (q.canEdit)
                            Expanded(
                              child: OutlinedButton(
                                onPressed: _edit,
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size.fromHeight(52),
                                  backgroundColor: Colors.white,
                                  foregroundColor: AppColors.ink,
                                  side: const BorderSide(color: AppColors.ink, width: 1.5),
                                  textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                                ),
                                child: const Text('Edit question'),
                              ),
                            ),
                          if (q.canEdit && q.canDelete) const SizedBox(width: 12),
                          if (q.canDelete)
                            Expanded(
                              child: FilledButton(
                                onPressed: _delete,
                                style: FilledButton.styleFrom(
                                  minimumSize: const Size.fromHeight(52),
                                  backgroundColor: const Color(0xFFFFB8B9),
                                  foregroundColor: AppColors.ink,
                                  textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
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
              const SizedBox(height: 16),
              Text(
                count == 0 ? 'No answers yet' : countText,
                style: const TextStyle(fontFamily: titleFont, fontSize: 20, height: 26 / 20, color: AppColors.ink),
              ),
              if (count > 1) ...[
                const SizedBox(height: 16),
                SegmentedPills(
                  labels: _filters.values.toList(),
                  selected: filterKeys.indexOf(_filter),
                  onChanged: (i) => _setFilter(filterKeys[i]),
                ),
              ],
              const SizedBox(height: 16),
              _answerSection(),
            ],
          ),
        ),
        bottomNavigationBar: Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: AppColors.line)),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: loggedIn
                  // Looks like a text field, but opens the sheet when tapped
                  ? InkWell(
                      onTap: _write,
                      borderRadius: BorderRadius.circular(24),
                      child: Container(
                        height: 52,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        decoration: BoxDecoration(
                          color: AppColors.brandTint,
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.edit_outlined, size: 24, color: AppColors.ink),
                            SizedBox(width: 10),
                            Text(
                              'Write an answer...',
                              style: TextStyle(fontSize: 16, color: Color(0xFF9AACA2)),
                            ),
                          ],
                        ),
                      ),
                    )
                  : FilledButton(
                      onPressed: _write, // shows the "Log in to answer" sheet
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.brand,
                        minimumSize: const Size.fromHeight(52),
                        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                      ),
                      child: const Text('Log in to answer'),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

// Up-vote or "Helpful" pill. Turns green when voted and gives a small pop.
class _VotePill extends StatelessWidget {
  const _VotePill({
    required this.voted,
    required this.label,
    required this.icon,
    required this.onTap,
    this.outlined = false,
  });

  final bool voted;
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    final fg = voted ? Colors.white : AppColors.ink;
    return Material(
      color: voted ? AppColors.brand : (outlined ? Colors.white : AppColors.page),
      shape: StadiumBorder(
        side: outlined && !voted ? const BorderSide(color: AppColors.line) : BorderSide.none,
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: outlined ? 14 : 12, vertical: outlined ? 10 : 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              TweenAnimationBuilder<double>(
                key: ValueKey(voted),
                tween: Tween(begin: voted ? 1.3 : 1.0, end: 1.0),
                duration: const Duration(milliseconds: 150),
                curve: Curves.easeOut,
                builder: (context, scale, child) => Transform.scale(scale: scale, child: child),
                child: Icon(icon, size: 24, color: fg),
              ),
              const SizedBox(width: 6),
              Text(label, style: TextStyle(fontSize: 14, height: 18 / 14, fontWeight: FontWeight.w700, color: fg)),
            ],
          ),
        ),
      ),
    );
  }
}

class _AnswerCard extends StatelessWidget {
  const _AnswerCard({
    required this.answer,
    required this.top,
    required this.onVote,
    required this.onEdit,
    required this.onDelete,
  });

  final Answer answer;
  final bool top;
  final VoidCallback onVote;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: top ? AppColors.brandTint : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: top
            ? Border.all(color: AppColors.brand, width: 1.5)
            : Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              GardenerAvatar(
                name: answer.authorName,
                initials: answer.authorInitials,
                picture: answer.authorPicture,
                size: 32,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      answer.authorName,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 14, height: 18 / 14, fontWeight: FontWeight.w700, color: AppColors.ink),
                    ),
                    Text(
                      '${timeAgo(answer.createdAt)} ago',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.inkSoft),
                    ),
                  ],
                ),
              ),
              if (answer.canEdit || answer.canDelete)
                PopupMenuButton<String>(
                  padding: EdgeInsets.zero,
                  icon: const Icon(Icons.more_vert, size: 20, color: AppColors.inkSoft),
                  onSelected: (value) => value == 'edit' ? onEdit() : onDelete(),
                  itemBuilder: (_) => [
                    if (answer.canEdit) const PopupMenuItem(value: 'edit', child: Text('Edit')),
                    if (answer.canDelete)
                      const PopupMenuItem(
                        value: 'delete',
                        child: Text('Delete', style: TextStyle(color: AppColors.danger)),
                      ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            answer.body,
            style: const TextStyle(fontSize: 16, height: 1.5, color: AppColors.ink),
          ),
          const SizedBox(height: 10),
          _VotePill(
            voted: answer.isVoted,
            label: 'Helpful · ${answer.voteCount}',
            icon: Icons.arrow_upward,
            onTap: onVote,
          ),
        ],
      ),
    );
  }
}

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
      padding: EdgeInsets.fromLTRB(20, 0, 20, 24 + MediaQuery.of(context).viewInsets.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Your answer',
                  style: TextStyle(fontFamily: titleFont, fontSize: 20, height: 26 / 20, color: AppColors.ink),
                ),
              ),
              SizedBox(
                width: 40,
                height: 40,
                child: IconButton(
                  tooltip: 'Close',
                  padding: EdgeInsets.zero,
                  style: IconButton.styleFrom(backgroundColor: AppColors.page),
                  onPressed: _busy ? null : () => Navigator.pop(context),
                  icon: const Icon(Icons.close, color: AppColors.ink),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Text('Answer', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.ink)),
          const SizedBox(height: 6),
          TextField(
            controller: _controller,
            enabled: !_busy,
            autofocus: true,
            minLines: 3,
            maxLines: 6,
            style: const TextStyle(fontSize: 16, color: AppColors.ink),
            decoration: InputDecoration(
              helperText: 'Share what worked for you. Be kind, we all started somewhere.',
              helperMaxLines: 2,
              errorText: _error,
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppColors.brand, width: 2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _busy ? null : _submit,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.brand,
              minimumSize: const Size.fromHeight(52),
              textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            child: Text(_busy ? 'Posting...' : 'Post answer'),
          ),
        ],
      ),
    );
  }
}
