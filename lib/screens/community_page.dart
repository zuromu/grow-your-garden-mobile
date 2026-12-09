import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'question_form_page.dart';
import 'question_thread_page.dart';
import '../models/question.dart';
import '../providers/auth_provider.dart';
import '../services/community_service.dart';
import '../theme/app_theme.dart';
import '../widgets/motion.dart';
import '../widgets/state_message.dart';
import '../services/event_service.dart' show ApiException, EventService;
import 'event_detail_page.dart' show showLoginSheet;

// Colors from the Figma that aren't in AppColors yet.
const _tagPink = Color(0xFFFFB8B9);
const _butter = Color(0xFFF5E5A8);

/// A gardener's round picture, or their initials on one of the Figma avatar colours.
/// The colour comes from the name, so the same person always gets the same one.
class GardenerAvatar extends StatelessWidget {
  const GardenerAvatar({super.key, required this.name, required this.initials, this.picture = '', this.size = 20});

  final String name;
  final String initials;
  final String picture;
  final double size;

  static const _colors = [_tagPink, Color(0xFFD1D4FF), _butter, AppColors.brandTint];

  @override
  Widget build(BuildContext context) => CircleAvatar(
        radius: size / 2,
        backgroundColor: _colors[name.hashCode.abs() % _colors.length],
        // The server can send "/profile/x/picture/", so make it a full address
        backgroundImage: picture.isEmpty
            ? null
            : NetworkImage(picture.startsWith('/') ? '${EventService.baseUrl}$picture' : picture),
        onBackgroundImageError: picture.isEmpty ? null : (_, _) {},
        child: picture.isEmpty
            ? Text(initials, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.ink))
            : null,
      );
}

/// "2 hr", "3 d", "1 mo" like the Figma cards.
String timeAgo(DateTime time) {
  final diff = DateTime.now().difference(time);
  if (diff.inDays >= 30) return '${diff.inDays ~/ 30} mo';
  if (diff.inDays >= 1) return '${diff.inDays} d';
  if (diff.inHours >= 1) return '${diff.inHours} hr';
  return '${diff.inMinutes} min';
}

enum QuestionSort {
  latest('latest', 'Latest'),
  popular('popular', 'Popular'),
  unpopular('unpopular', 'Unpopular'),
  mine('mine', 'Mine');

  const QuestionSort(this.key, this.label);
  final String key; // what the API expects in ?filter=
  final String label;
}

class CommunityPage extends StatefulWidget {
  const CommunityPage({super.key});

  @override
  State<CommunityPage> createState() => _CommunityPageState();
}

class _CommunityPageState extends State<CommunityPage> {
  QuestionSort _sort = QuestionSort.latest;

  // The page owns the list now, so one card can change after a vote
  List<Question> _items = [];
  bool _loading = true;
  Object? _error;

  final _searchController = TextEditingController();
  Timer? _searchTimer;
  String _query = '';

  // Counts requests, so an old slow answer can't overwrite a newer one
  int _request = 0;
  // Ids of questions whose vote request is still running
  final _voting = <int>{};

  String? _token;
  bool _started = false;

  CommunityService get _service =>
      CommunityService(token: context.read<AuthProvider>().token);

  // Runs once at the start, and again whenever the login token changes
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final token = context.watch<AuthProvider>().token;
    if (!_started || token != _token) {
      _started = true;
      _token = token;
      if (token == null && _sort == QuestionSort.mine) {
        _sort = QuestionSort.latest;
      }
      _load();
    }
  }

  @override
  void dispose() {
    _searchTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load({bool silent = false}) async {
    final request = ++_request;
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final data = await _service.getQuestions(
        query: _query,
        filter: _sort.key,
      );
      if (!mounted || request != _request) return;
      setState(() {
        _items = data;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted || request != _request) return;
      // A silent reload that fails keeps the old list instead of showing an error
      if (silent) return;
      setState(() {
        _error = e;
        _loading = false;
      });
    }
  }

  void _onSearchChanged(String text) {
    _searchTimer?.cancel();
    _searchTimer = Timer(const Duration(milliseconds: 300), () {
      _query = text.trim();
      _load();
    });
  }

  void _clearSearch() {
    _searchTimer?.cancel();
    _searchController.clear();
    _query = '';
    _load();
  }

  Future<void> _ask() async {
    // Guests never reach the form
    if (context.read<AuthProvider>().token == null) {
      showLoginSheet(context, 'Log in to ask a question');
      return;
    }
    final created = await Navigator.push<Question>(
      context,
      MaterialPageRoute(builder: (_) => QuestionFormPage(service: _service)),
    );
    if (created == null || !mounted) return;
    // Put the new question at the top without reloading the whole list
    setState(() => _items = [created, ..._items]);
    _toast('Question posted');
  }

  Future<void> _openThread(Question question) async {
    final result = await Navigator.push<Object>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            QuestionThreadPage(question: question, service: _service),
      ),
    );
    if (!mounted) return;
    if (result == 'deleted') {
      setState(
        () => _items = [
          for (final q in _items)
            if (q.id != question.id) q,
        ],
      );
      _toast('Question deleted. It has been removed from the community.');
    } else if (result is Question) {
      _replace(result);
    }
    _load(silent: true);
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  // Swaps one question in the list for a new copy
  void _replace(Question updated) {
    setState(() {
      _items = [for (final q in _items) q.id == updated.id ? updated : q];
    });
  }

  Future<void> _vote(Question question) async {
    // Guests never reach the server
    if (context.read<AuthProvider>().token == null) {
      showLoginSheet(context, 'Log in to vote');
      return;
    }
    // A toggle cancels itself if sent twice, so ignore taps while one is running
    if (!_voting.add(question.id)) return;

    // Change the screen right away, then fix it with the server's answer
    _replace(
      question.copyWith(
        isVoted: !question.isVoted,
        voteCount: question.voteCount + (question.isVoted ? -1 : 1),
      ),
    );
    try {
      final result = await _service.voteQuestion(question.id);
      if (!mounted) return;
      _replace(
        question.copyWith(isVoted: result.voted, voteCount: result.voteCount),
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      _replace(question); // undo
      _toast(error.message);
    } finally {
      _voting.remove(question.id);
    }
  }

  Widget _message(Widget box) => RefreshIndicator(
    onRefresh: _load,
    child: ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      children: [box],
    ),
  );

  // Loading, error, empty, or the cards
  Widget _body() {
    if (_loading) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [for (var i = 0; i < 3; i++) const _QuestionSkeleton()],
      );
    }
    if (_error != null) {
      return _message(
        StateMessage(
          icon: Icons.cloud_off_outlined,
          title: "Couldn't load questions",
          message: _error is ApiException
              ? (_error as ApiException).message
              : 'Check your connection and try again.',
          buttonLabel: 'Try again',
          onPressed: _load,
          error: true,
        ),
      );
    }
    if (_items.isEmpty) {
      if (_query.isNotEmpty) {
        return _message(
          StateMessage(
            big: true,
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
        StateMessage(
          big: true,
          circleColor: _butter,
          icon: Icons.forum_outlined,
          title: 'No questions yet',
          message:
              'Be the first to ask the community something about your plants.',
          buttonLabel: 'Ask a question',
          onPressed: _ask,
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        itemCount: _items.length,
        itemBuilder: (context, i) => EnterUp(
          key: ValueKey(_items[i].id),
          index: i,
          child: Pressable(
            child: QuestionCard(
              question: _items[i],
              onVote: () => _vote(_items[i]),
              onTap: () => _openThread(_items[i]),
            ),
          ),
        ),
      ),
    );
  }

  Widget _chip(QuestionSort option) {
    final selected = _sort == option;
    return ChoiceChip(
      label: Text(option.label),
      selected: selected,
      onSelected: (_) {
        setState(() => _sort = option);
        _load(silent: false);
      },
      showCheckmark: false,
      backgroundColor: Colors.white,
      selectedColor: AppColors.brand,
      shape: const StadiumBorder(),
      side: selected ? BorderSide.none : const BorderSide(color: AppColors.line),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      labelPadding: EdgeInsets.zero,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      visualDensity: const VisualDensity(vertical: 0.5),
      labelStyle: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: selected ? Colors.white : AppColors.ink,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final loggedIn = context.watch<AuthProvider>().token != null;
    return Scaffold(
      appBar: AppBar(title: const Text('Community')),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
            child: SizedBox(
              height: 48,
              child: TextField(
                controller: _searchController,
                onChanged: _onSearchChanged,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Search questions or plants...',
                  hintStyle: const TextStyle(color: Color(0xFF9AACA2)),
                  prefixIcon: const Icon(Icons.search, color: AppColors.ink),
                  contentPadding: EdgeInsets.zero,
                  filled: true,
                  fillColor: AppColors.brandTint,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                for (final option in [QuestionSort.latest, QuestionSort.popular, QuestionSort.unpopular]) ...[
                  _chip(option),
                  const SizedBox(width: 8),
                ],
                if (loggedIn) ...[
                  // Figma 1202:13926: a thin line between the sorts and "Mine"
                  Container(width: 1, height: 24, color: AppColors.line),
                  const SizedBox(width: 8),
                  _chip(QuestionSort.mine),
                ],
              ],
            ),
          ),
          Expanded(child: _body()),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _ask,
        backgroundColor: AppColors.brand,
        foregroundColor: Colors.white,
        shape: const StadiumBorder(),
        extendedPadding: const EdgeInsets.symmetric(horizontal: 20),
        extendedTextStyle: const TextStyle(fontFamily: bodyFont, fontSize: 16, fontWeight: FontWeight.w700),
        icon: const Icon(Icons.add),
        label: const Text('Ask a question'),
      ),
    );
  }
}

// Grey placeholder in the shape of a question card (Figma 997:8852)
class _QuestionSkeleton extends StatelessWidget {
  const _QuestionSkeleton();

  @override
  Widget build(BuildContext context) => Shimmer(
        child: Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: const Padding(
            padding: EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonBox(width: 48, height: 56, radius: 14),
                SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonBox(width: 240, height: 16),
                    SizedBox(height: 8),
                    SkeletonBox(width: 200, height: 12),
                    SizedBox(height: 8),
                    SkeletonBox(width: 120, height: 18, radius: 9),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
}

class QuestionCard extends StatelessWidget {
  const QuestionCard({
    super.key,
    required this.question,
    required this.onVote,
    required this.onTap,
  });

  final Question question;
  final VoidCallback onVote;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final answers = question.answerCount;
    final voted = question.isVoted;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Vote box: tap to vote or remove your vote
              InkWell(
                onTap: onVote,
                borderRadius: BorderRadius.circular(14),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  curve: Curves.easeOut,
                  width: 48,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: voted ? AppColors.brand : AppColors.page,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    children: [
                      Icon(Icons.arrow_upward, size: 24, color: voted ? Colors.white : AppColors.ink),
                      const SizedBox(height: 2),
                      Text(
                        '${question.voteCount}',
                        style: TextStyle(
                          fontSize: 17,
                          height: 22 / 17,
                          fontWeight: FontWeight.w700,
                          color: voted ? Colors.white : AppColors.ink,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      question.title,
                      style: const TextStyle(fontSize: 17, height: 22 / 17, fontWeight: FontWeight.w700, color: AppColors.ink),
                    ),
                    if (question.body.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        question.body,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 14, height: 20 / 14, color: AppColors.inkSoft),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        if (question.plantName != null)
                          _Pill(text: question.plantName!, color: _tagPink),
                        if (answers == 0)
                          const _Pill(text: 'No answers yet', color: _butter)
                        else
                          _Pill(
                            text: answers == 1 ? '1 answer' : '$answers answers',
                            color: AppColors.brandTint,
                            textColor: AppColors.brand,
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        GardenerAvatar(
                          name: question.authorName,
                          initials: question.authorInitials,
                          picture: question.authorPicture,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            '${question.authorName} · ${timeAgo(question.createdAt)}',
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.inkSoft),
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
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.text, required this.color, this.textColor = AppColors.ink});

  final String text;
  final Color color;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 12, height: 16 / 12, fontWeight: FontWeight.w600, color: textColor),
      ),
    );
  }
}
