import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data/friends_store.dart';
import '../theme.dart';

// Things people do with friends need the internet, so they can fail.

/// Does something with friends. Returns what went wrong, or null if it worked.
Future<String?> tryFriends(Future<void> Function() action) async {
  try {
    await action().timeout(const Duration(seconds: 15));
    return null;
  } on FriendsException catch (e) {
    return e.message;
  } catch (_) {
    return "That didn't work. Check your internet connection and try again.";
  }
}

/// Like [tryFriends], but shows what went wrong at the bottom of the screen.
/// True if it worked.
Future<bool> doWithFriends(
    BuildContext context, Future<void> Function() action) async {
  final messenger = ScaffoldMessenger.of(context);
  final problem = await tryFriends(action);
  if (problem != null) {
    messenger.showSnackBar(SnackBar(content: Text(problem)));
  }
  return problem == null;
}

/// Asks for one line of text and does [onDone] with it. Stays open and says
/// what went wrong if that fails. True if it worked.
Future<bool> askForText(
  BuildContext context, {
  required String title,
  required String label,
  required String button,
  required Future<void> Function(String text) onDone,
  String initial = '',
  String? help,
  int? maxLength,
  TextCapitalization capitalization = TextCapitalization.words,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (_) => _TextDialog(title, label, button, onDone, initial, help,
          maxLength, capitalization),
    ) ??
    false;

class _TextDialog extends StatefulWidget {
  const _TextDialog(this.title, this.label, this.button, this.onDone,
      this.initial, this.help, this.maxLength, this.capitalization);

  final String title;
  final String label;
  final String button;
  final Future<void> Function(String text) onDone;
  final String initial;
  final String? help;
  final int? maxLength;
  final TextCapitalization capitalization;

  @override
  State<_TextDialog> createState() => _TextDialogState();
}

class _TextDialogState extends State<_TextDialog> {
  late final _text = TextEditingController(text: widget.initial);
  String? _problem;
  bool _busy = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _done() async {
    final text = _text.text.trim();
    if (text.isEmpty || _busy) return;
    setState(() {
      _busy = true;
      _problem = null;
    });
    final problem = await tryFriends(() => widget.onDone(text));
    if (!mounted) return;
    if (problem == null) return Navigator.pop(context, true);
    setState(() {
      _busy = false;
      _problem = problem;
    });
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(widget.title),
        scrollable: true,
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.help != null) ...[
              Text(widget.help!,
                  style: const TextStyle(color: kMuted, height: 1.4)),
              const SizedBox(height: 16),
            ],
            TextField(
              controller: _text,
              autofocus: true,
              maxLength: widget.maxLength,
              textCapitalization: widget.capitalization,
              decoration: InputDecoration(
                labelText: widget.label,
                errorText: _problem,
                errorMaxLines: 4,
              ),
              onChanged: (_) => setState(() => _problem = null),
              onSubmitted: (_) => _done(),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: _busy || _text.text.trim().isEmpty ? null : _done,
            child: Text(_busy ? 'One moment...' : widget.button),
          ),
        ],
      );
}

/// Someone's first letter in a circle.
class FriendBadge extends StatelessWidget {
  const FriendBadge(this.name, {super.key});

  final String name;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: CircleAvatar(
          radius: 22,
          backgroundColor: const Color(0xFF17405A),
          foregroundColor: Colors.white,
          child: Text(
            name.isEmpty ? '?' : name.characters.first.toUpperCase(),
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
        ),
      );
}
