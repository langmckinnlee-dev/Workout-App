import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../data/app_store.dart';
import '../models/exercise_library.dart';
import '../models/muscle.dart';
import '../models/workout.dart';
import '../theme.dart';

/// Slides up from the bottom so the user can pick a preset exercise or make a
/// custom one. Returns the new Exercise, or null if they close it.
Future<Exercise?> showAddExerciseSheet(BuildContext context) {
  return showModalBottomSheet<Exercise>(
    context: context,
    isScrollControlled: true,
    backgroundColor: const Color(0xFF111111),
    builder: (_) => const _AddExerciseSheet(),
  );
}

List<MuscleGroup> _toMuscles(dynamic names) => [
      for (final n in (names as List? ?? const []))
        MuscleGroup.values.byName(n as String)
    ];

class _AddExerciseSheet extends StatefulWidget {
  const _AddExerciseSheet();

  @override
  State<_AddExerciseSheet> createState() => _AddExerciseSheetState();
}

class _AddExerciseSheetState extends State<_AddExerciseSheet> {
  final _store = AppStore.instance;
  final _nameController = TextEditingController();
  final Set<MuscleGroup> _main = {}; // primary muscles for a custom exercise
  final Set<MuscleGroup> _helping = {}; // secondary muscles

  /// Maps each "Your exercises" entry to its original (lowercased) name, so
  /// edits and removals are stored against the name used in past workouts.
  final Map<PresetExercise, String> _keyOf = {};

  /// Everything we can suggest: exercises you've logged before + the presets.
  late List<PresetExercise> _known = _buildKnown();

  String _query = '';
  bool _custom = false;
  bool _autofilled = false; // true right after a suggestion was tapped
  String? _editingKey; // set while editing one of "Your exercises"

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  /// Your own previously logged exercises (listed first), then the presets.
  List<PresetExercise> _buildKnown() {
    _keyOf.clear();
    final presetNames = {for (final p in kPresetExercises) p.name.toLowerCase()};
    final mine = <String, PresetExercise>{};

    final logged =
        _store.exercisesBetween(DateTime(2000), DateTime(2100));
    for (final e in logged) {
      final name = e.name.trim();
      final key = name.toLowerCase();
      if (key.isEmpty || presetNames.contains(key)) continue;
      if (_store.hiddenExercises.contains(key)) continue; // removed by user

      // Old exercises without saved muscles: use the name-based guess.
      final guess = e.primary.isEmpty ? muscleTargetFor(name) : null;
      final edit = _store.exerciseEdits[key];
      final candidate = PresetExercise(
        edit != null ? edit['name'] as String : name,
        'Your exercises',
        edit != null
            ? _toMuscles(edit['primary'])
            : (e.primary.isNotEmpty ? e.primary : (guess?.primary ?? const [])),
        edit != null
            ? _toMuscles(edit['secondary'])
            : (e.primary.isNotEmpty
                ? e.secondary
                : (guess?.secondary ?? const [])),
      );
      final existing = mine[key];
      // Prefer a copy that has muscles.
      if (existing == null ||
          (existing.primary.isEmpty && candidate.primary.isNotEmpty)) {
        mine[key] = candidate;
        _keyOf[candidate] = key;
      }
    }

    final sorted = mine.values.toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return [...sorted, ...kPresetExercises];
  }

  /// Exercises matching [query]: names that START with it first, then names
  /// that merely contain it.
  List<PresetExercise> _matching(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return _known;
    final starts = <PresetExercise>[];
    final contains = <PresetExercise>[];
    for (final p in _known) {
      final n = p.name.toLowerCase();
      if (n.startsWith(q)) {
        starts.add(p);
      } else if (n.contains(q)) {
        contains.add(p);
      }
    }
    return [...starts, ...contains];
  }

  /// A few autofill suggestions for the name being typed (skips exact matches).
  List<PresetExercise> _suggestions(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return const [];
    return _matching(query)
        .where((p) => p.name.toLowerCase() != q)
        .take(5)
        .toList();
  }

  void _startCustom(String name) {
    setState(() {
      _custom = true;
      _editingKey = null;
      _autofilled = false;
      _nameController.text = name;
    });
  }

  /// Opens the custom form pre-filled with one of "Your exercises".
  void _startEdit(PresetExercise p) {
    setState(() {
      _custom = true;
      _editingKey = _keyOf[p];
      _autofilled = true;
      _nameController.text = p.name;
      _main
        ..clear()
        ..addAll(p.primary);
      _helping
        ..clear()
        ..addAll(p.secondary);
    });
  }

  /// Leaves the custom form (back arrow), clearing it if we were editing.
  void _leaveCustom() {
    setState(() {
      if (_editingKey != null) {
        _nameController.clear();
        _main.clear();
        _helping.clear();
      }
      _custom = false;
      _editingKey = null;
    });
  }

  Future<void> _saveEdit() async {
    final key = _editingKey;
    if (key == null) return;
    await _store.editExercise(
      key,
      _nameController.text.trim(),
      _main.map((m) => m.name).toList(),
      _helping.map((m) => m.name).toList(),
    );
    if (!mounted) return;
    setState(() {
      _known = _buildKnown();
      _custom = false;
      _editingKey = null;
      _nameController.clear();
      _main.clear();
      _helping.clear();
    });
  }

  Future<void> _delete(PresetExercise p) async {
    final key = _keyOf[p];
    if (key == null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove exercise?'),
        content: Text(
            '"${p.name}" will be removed from your list. Past workouts that used it are not changed.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Remove',
                  style: TextStyle(color: Colors.redAccent))),
        ],
      ),
    );
    if (ok != true) return;
    await _store.hideExercise(key);
    if (!mounted) return;
    setState(() => _known = _buildKnown());
  }

  /// Fills the name and both muscle groups from a suggestion.
  void _autofill(PresetExercise p) {
    setState(() {
      _nameController.text = p.name;
      _nameController.selection =
          TextSelection.collapsed(offset: p.name.length);
      _main
        ..clear()
        ..addAll(p.primary);
      _helping
        ..clear()
        ..addAll(p.secondary);
      _autofilled = true;
    });
    FocusScope.of(context).unfocus(); // hide the keyboard so the chips show
  }

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.viewInsetsOf(context).bottom; // keyboard height
    final screenHeight = MediaQuery.sizeOf(context).height;

    return Padding(
      padding: EdgeInsets.only(bottom: inset),
      child: SizedBox(
        height: math.min(screenHeight * 0.85, screenHeight - inset - 48),
        child: _custom ? _buildCustom(context) : _buildPresets(context),
      ),
    );
  }

  /// "Chest · Triceps" in green, with helper muscles after a "+" in grey.
  Widget _muscleSummary(PresetExercise p) {
    if (p.primary.isEmpty) {
      return const Text('No muscles set',
          style: TextStyle(color: Colors.white54));
    }
    return Text.rich(TextSpan(children: [
      TextSpan(
        text: p.primary.map((m) => m.label).join(' · '),
        style: const TextStyle(color: kBlue),
      ),
      if (p.secondary.isNotEmpty)
        TextSpan(
          text: '   +  ${p.secondary.map((m) => m.label).join(' · ')}',
          style: const TextStyle(color: kGreen),
        ),
    ]));
  }

  // ---- preset list ---------------------------------------------------------

  Widget _buildPresets(BuildContext context) {
    final q = _query.trim();

    final items = <Widget>[
      ListTile(
        leading: const Icon(Icons.edit, color: kBlue),
        title: Text(q.isEmpty ? 'Custom exercise' : 'Custom exercise: "$q"'),
        subtitle: const Text('Name it and pick the muscles yourself',
            style: TextStyle(color: Colors.white54)),
        onTap: () => _startCustom(q),
      ),
    ];

    if (q.isEmpty) {
      // Browsing: grouped under category headings.
      String? lastCategory;
      for (final p in _known) {
        if (p.category != lastCategory) {
          lastCategory = p.category;
          items.add(Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: Text(
              p.category.toUpperCase(),
              style: const TextStyle(
                color: kBlue,
                fontSize: 12,
                fontWeight: FontWeight.bold,
                letterSpacing: 1,
              ),
            ),
          ));
        }
        items.add(_exerciseTile(p));
      }
    } else {
      // Searching: one flat list, best matches first.
      final matches = _matching(q);
      if (matches.isEmpty) {
        items.add(const Padding(
          padding: EdgeInsets.all(16),
          child: Text('No matches. Tap "Custom exercise" above to create it.',
              style: TextStyle(color: Colors.white54)),
        ));
      }
      for (final p in matches) {
        items.add(_exerciseTile(p));
      }
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 8, 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Add exercise',
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(color: kBlue),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: TextField(
            decoration: const InputDecoration(
              hintText: 'Search exercises',
              prefixIcon: Icon(Icons.search),
              border: OutlineInputBorder(),
            ),
            onChanged: (v) => setState(() => _query = v),
          ),
        ),
        Expanded(child: ListView(children: items)),
      ],
    );
  }

  Widget _exerciseTile(PresetExercise p) {
    final isMine = _keyOf.containsKey(p); // only "Your exercises" can be changed
    return ListTile(
      title: Text(p.name),
      subtitle: _muscleSummary(p),
      onTap: () => Navigator.pop(context, p.toExercise()),
      trailing: !isMine
          ? null
          : PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert, color: Colors.white70),
              onSelected: (v) => v == 'edit' ? _startEdit(p) : _delete(p),
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'edit', child: Text('Edit')),
                PopupMenuItem(
                  value: 'delete',
                  child: Text('Remove',
                      style: TextStyle(color: Colors.redAccent)),
                ),
              ],
            ),
    );
  }

  // ---- custom exercise -----------------------------------------------------

  /// Tap once = primary, twice = secondary, a third time clears it.
  void _cycle(MuscleGroup m) {
    setState(() {
      if (_main.contains(m)) {
        _main.remove(m);
        _helping.add(m);
      } else if (_helping.contains(m)) {
        _helping.remove(m);
      } else {
        _main.add(m);
      }
    });
  }

  Widget _muscleChip(MuscleGroup m) {
    final color = _main.contains(m)
        ? kBlue
        : (_helping.contains(m) ? kGreen : null);
    return ActionChip(
      label: Text(m.label),
      backgroundColor: color,
      labelStyle: TextStyle(
        color: color == null ? Colors.white : Colors.black,
        fontWeight: color == null ? null : FontWeight.w600,
      ),
      onPressed: () => _cycle(m),
    );
  }

  Widget _muscleKey() {
    Widget row(Color color, String text) => Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Row(
            children: [
              Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(text,
                    style: const TextStyle(color: Colors.white70, fontSize: 13)),
              ),
            ],
          ),
        );

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.white24),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Key',
              style: TextStyle(
                  color: Colors.white54,
                  fontSize: 12,
                  fontWeight: FontWeight.bold)),
          row(kBlue, 'Tap once: primary (the main muscle worked)'),
          row(kGreen, 'Tap twice: secondary (a helping muscle)'),
          row(Colors.white24, 'Tap a third time: clear it'),
        ],
      ),
    );
  }

  Widget _buildCustom(BuildContext context) {
    final editing = _editingKey != null;
    final canAdd = _nameController.text.trim().isNotEmpty;
    final suggestions = (_autofilled || editing)
        ? const <PresetExercise>[]
        : _suggestions(_nameController.text);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: _leaveCustom,
            ),
            Text(
              editing ? 'Edit exercise' : 'Custom exercise',
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(color: kBlue),
            ),
          ],
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _nameController,
          autofocus: !editing,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            labelText: 'Exercise name',
            border: OutlineInputBorder(),
          ),
          onChanged: (_) => setState(() => _autofilled = false),
        ),
        if (suggestions.isNotEmpty) ...[
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              border: Border.all(color: Colors.white24),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(12, 8, 12, 0),
                  child: Text(
                    'Suggestions · tap to autofill',
                    style: TextStyle(color: Colors.white54, fontSize: 12),
                  ),
                ),
                for (final p in suggestions)
                  ListTile(
                    dense: true,
                    leading: Icon(
                      p.category == 'Your exercises'
                          ? Icons.history
                          : Icons.fitness_center,
                      size: 18,
                      color: Colors.white54,
                    ),
                    title: Text(p.name),
                    subtitle: _muscleSummary(p),
                    onTap: () => _autofill(p),
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 16),
        Text('Muscles worked', style: Theme.of(context).textTheme.titleMedium),
        const Text(
          'Tap a muscle once for primary, twice for secondary.',
          style: TextStyle(color: Colors.white54),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [for (final m in MuscleGroup.values) _muscleChip(m)],
        ),
        const SizedBox(height: 16),
        _muscleKey(),
        const SizedBox(height: 24),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: kBlue,
            foregroundColor: Colors.black,
            padding: const EdgeInsets.symmetric(vertical: 16),
          ),
          onPressed: canAdd
              ? () async {
                  if (editing) return _saveEdit();
                  // Re-adding a removed exercise brings it back to the list.
                  await _store.unhideExercise(_nameController.text);
                  if (!mounted) return;
                  Navigator.pop(
                    context,
                    Exercise(
                      _nameController.text.trim(),
                      primary: _main.toList(),
                      secondary: _helping.toList(),
                    ),
                  );
                }
              : null,
          child: Text(editing ? 'Save changes' : 'Add exercise'),
        ),
      ],
    );
  }
}