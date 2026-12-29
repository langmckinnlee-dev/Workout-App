import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/friends_store.dart';
import '../models/challenge.dart';
import '../models/shared_workout.dart';
import '../theme.dart';
import '../widgets/challenge_card.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/friend_actions.dart';
import '../widgets/ui.dart';
import 'friend_page.dart';
import 'new_challenge_page.dart';

/// Friends, and challenges with them. Starts with an explanation, because
/// nothing is shared until the user turns it on.
class ChallengesPage extends StatelessWidget {
  const ChallengesPage({super.key, this.name});

  /// The user's full name. The first part is suggested as the name to show.
  final String? name;

  @override
  Widget build(BuildContext context) {
    final store = FriendsStore.instance;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => Scaffold(
        appBar: PageAppBar('Challenges', actions: [
          if (store.isOn) _menu(context),
        ]),
        body: PageBody(
          child: store.failed
              ? _failed()
              : !store.loaded
                  ? const Center(child: CircularProgressIndicator())
                  : store.isOn
                      ? _content(context)
                      : _TurnOn(name?.trim().split(' ').first ?? ''),
        ),
      ),
    );
  }

  Widget _failed() => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                "Friends and challenges couldn't be loaded. Your own workouts "
                'are fine. Check your internet connection and try again.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: FriendsStore.instance.retry,
                child: const Text('Try again'),
              ),
            ],
          ),
        ),
      );

  Widget _menu(BuildContext context) => PopupMenuButton<void>(
        tooltip: 'Options',
        itemBuilder: (_) => [
          PopupMenuItem(
              onTap: () => _rename(context), child: const Text('Change name')),
          PopupMenuItem(
              onTap: () => _changeCode(context),
              child: const Text('Get a new code')),
          PopupMenuItem(
              onTap: () => _turnOff(context),
              child: const Text('Stop sharing', style: TextStyle(color: kRed))),
        ],
      );

  void _rename(BuildContext context) => askForText(
        context,
        title: 'Your name',
        help: 'Friends and people in your challenges see this.',
        label: 'Name',
        button: 'Save',
        initial: FriendsStore.instance.name ?? '',
        maxLength: kMaxNameLength,
        onDone: FriendsStore.instance.rename,
      );

  Future<void> _changeCode(BuildContext context) async {
    final ok = await confirmDelete(
      context,
      title: 'Get a new code?',
      message: 'Your old code stops working. You keep your friends.',
      action: 'New code',
    );
    if (ok && context.mounted) {
      await doWithFriends(context, FriendsStore.instance.changeCode);
    }
  }

  Future<void> _turnOff(BuildContext context) async {
    final ok = await confirmDelete(
      context,
      title: 'Stop sharing?',
      message: "Friends won't see your workouts anymore. All your friends are "
          'removed, you leave your challenges, and the ones you made are '
          'deleted. Your own workouts stay.',
      action: 'Stop sharing',
    );
    if (ok && context.mounted) {
      await doWithFriends(context, FriendsStore.instance.turnOff);
    }
  }

  void _addFriend(BuildContext context) => askForText(
        context,
        title: 'Add a friend',
        help: "Ask them for their code. It's on this page in their app. Once "
            "they accept, you can see each other's workouts.",
        label: 'Friend code',
        button: 'Add',
        capitalization: TextCapitalization.characters,
        onDone: FriendsStore.instance.addFriend,
      );

  void _newChallenge(BuildContext context, List<Friend> friends) =>
      Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) => NewChallengePage(friends: friends)));

  Future<void> _leave(BuildContext context, Challenge challenge) async {
    final store = FriendsStore.instance;
    final mine = challenge.by == store.uid;
    final ok = await confirmDelete(
      context,
      title: mine ? 'Delete this challenge?' : 'Leave this challenge?',
      item: DeleteItem(
        icon: challengeIcon(challenge.metric),
        color: kOrange,
        name: challenge.title,
        details: challenge.timeText(DateTime.now()),
      ),
      message: mine
          ? 'You made it, so it will be deleted for everyone.'
          : 'Your score will be removed from it.',
      action: mine ? 'Delete' : 'Leave',
    );
    if (ok && context.mounted) {
      await doWithFriends(context, () => store.leave(challenge));
    }
  }

  Widget _content(BuildContext context) {
    final store = FriendsStore.instance;
    final friends = store.friendsWith(FriendStatus.accepted);
    final requests = store.friendsWith(FriendStatus.askedMe);
    final waiting = store.friendsWith(FriendStatus.waiting);
    final invitations = store.invitations;
    final challenges = store.challenges;
    const gap = SizedBox(height: 12);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
      children: [
        for (final f in requests) ...[
          _Question(
            icon: Icons.person_add,
            title: '${f.name} wants to be friends',
            text: "You'll see each other's workouts.",
            yes: 'Accept',
            onYes: () => doWithFriends(context, () => store.accept(f)),
            onNo: () => doWithFriends(context, () => store.remove(f)),
          ),
          gap,
        ],
        for (final c in invitations) ...[
          _Question(
            icon: challengeIcon(c.metric),
            title: '${c.nameOf(c.by)} challenges you',
            text: '${c.title}. ${c.timeText(DateTime.now())}. Everyone in it '
                'sees your name and score.',
            yes: 'Join',
            onYes: () => doWithFriends(context, () => store.join(c)),
            onNo: () => doWithFriends(context, () => store.leave(c)),
          ),
          gap,
        ],
        if (challenges.isEmpty)
          _empty(
            context,
            friends.isEmpty
                ? 'Add a friend below, then challenge them.'
                : 'No challenges yet. Start one with your friends.',
          )
        else
          for (final c in challenges) ...[
            ChallengeCard(
              key: ValueKey(c.id),
              challenge: c,
              me: store.uid,
              onLeave: () => _leave(context, c),
            ),
            gap,
          ],
        if (friends.isNotEmpty) ...[
          if (challenges.isEmpty) gap,
          FilledButton.icon(
            onPressed: () => _newChallenge(context, friends),
            icon: const Icon(Icons.add),
            label: const Text('New challenge'),
          ),
        ],
        const SizedBox(height: 28),
        Text('Friends', style: Theme.of(context).textTheme.titleLarge),
        gap,
        for (final f in friends) ...[
          Panel(
            padding: const EdgeInsets.all(14),
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => FriendPage(friend: f))),
            child: Row(
              children: [
                FriendBadge(f.name),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(f.name,
                          style: const TextStyle(
                              fontSize: 17, fontWeight: FontWeight.w700)),
                      const Text('See workouts',
                          style: TextStyle(color: kMuted)),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: kMuted),
              ],
            ),
          ),
          gap,
        ],
        for (final f in waiting) ...[
          Panel(
            padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
            child: Row(
              children: [
                FriendBadge(f.name),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(f.name,
                          style: const TextStyle(
                              fontSize: 17, fontWeight: FontWeight.w700)),
                      const Text("Hasn't accepted yet",
                          style: TextStyle(color: kMuted)),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, size: 20, color: kMuted),
                  tooltip: 'Take back request',
                  onPressed: () =>
                      doWithFriends(context, () => store.remove(f)),
                ),
              ],
            ),
          ),
          gap,
        ],
        _MyCode(store.code!, onAdd: () => _addFriend(context)),
      ],
    );
  }

  Widget _empty(BuildContext context, String text) => Panel(
        child: Row(
          children: [
            const IconBadge(Icons.emoji_events, color: kOrange),
            const SizedBox(width: 14),
            Expanded(child: Text(text, style: const TextStyle(fontSize: 16))),
          ],
        ),
      );
}

/// A friend request or an invitation, with a yes and a no.
class _Question extends StatelessWidget {
  const _Question({
    required this.icon,
    required this.title,
    required this.text,
    required this.yes,
    required this.onYes,
    required this.onNo,
  });

  final IconData icon;
  final String title;
  final String text;
  final String yes;
  final VoidCallback onYes;
  final VoidCallback onNo;

  @override
  Widget build(BuildContext context) => Panel(
        outline: kBlue,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                IconBadge(icon),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: const TextStyle(
                              fontSize: 17, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 2),
                      Text(text, style: const TextStyle(color: kMuted)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: kSurfaceHigh,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: onNo,
                    child: const Text('No thanks'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(onPressed: onYes, child: Text(yes)),
                ),
              ],
            ),
          ],
        ),
      );
}

class _MyCode extends StatelessWidget {
  const _MyCode(this.code, {required this.onAdd});

  final String code;
  final VoidCallback onAdd;

  Future<void> _copy(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(text: FriendsStore.showCode(code)));
    messenger.showSnackBar(
        const SnackBar(content: Text('Copied. Send it to your friend.')));
  }

  @override
  Widget build(BuildContext context) => Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Your friend code', style: TextStyle(color: kMuted)),
            Row(
              children: [
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      FriendsStore.showCode(code),
                      style: const TextStyle(
                          fontSize: 28,
                          letterSpacing: 2,
                          fontWeight: FontWeight.w900),
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.copy, color: kBlue),
                  tooltip: 'Copy code',
                  onPressed: () => _copy(context),
                ),
              ],
            ),
            const SizedBox(height: 10),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF17405A),
                foregroundColor: Colors.white,
              ),
              onPressed: onAdd,
              icon: const Icon(Icons.person_add),
              label: const Text('Add a friend'),
            ),
          ],
        ),
      );
}

/// Explains what is shared and asks for a name before turning it on.
class _TurnOn extends StatefulWidget {
  const _TurnOn(this.name);

  final String name;

  @override
  State<_TurnOn> createState() => _TurnOnState();
}

class _TurnOnState extends State<_TurnOn> {
  late final _name = TextEditingController(
      text: widget.name.characters.take(kMaxNameLength).toString());
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _turnOn() async {
    setState(() => _busy = true);
    await doWithFriends(
        context, () => FriendsStore.instance.turnOn(_name.text.trim()));
    if (mounted) setState(() => _busy = false);
  }

  Widget _fact(IconData icon, Color color, String title, String text) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconBadge(icon, color: color),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(text, style: const TextStyle(color: kMuted, height: 1.4)),
              ],
            ),
          ),
        ],
      );

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          Text('Train with friends',
              style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 6),
          const Text(
            "See each other's workouts, and find out who lifts the most.",
            style: TextStyle(fontSize: 16),
          ),
          const SizedBox(height: 20),
          Panel(
            child: Column(
              children: [
                _fact(
                    Icons.visibility,
                    kGreen,
                    'Friends you accept can see',
                    'Your workouts from the last $kSharedDays days: exercises, '
                        'equipment, sets, weights, reps, times and distances.'),
                const SizedBox(height: 18),
                _fact(
                    Icons.visibility_off,
                    kRed,
                    "They can't see",
                    'Your body weight, water, email address or older '
                        'workouts.'),
                const SizedBox(height: 18),
                _fact(
                    Icons.emoji_events,
                    kOrange,
                    'In a challenge',
                    'Everyone in it sees your name and score, even if you '
                        "aren't friends."),
              ],
            ),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _name,
            maxLength: kMaxNameLength,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'The name friends see',
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: _busy || _name.text.trim().isEmpty ? null : _turnOn,
            child: Text(_busy ? 'One moment...' : 'Start sharing'),
          ),
          const SizedBox(height: 10),
          const Text(
            'You can stop at any time, which takes it all back.',
            textAlign: TextAlign.center,
            style: TextStyle(color: kMuted),
          ),
        ],
      );
}
