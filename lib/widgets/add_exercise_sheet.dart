import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../data/app_store.dart';
import '../models/cardio.dart';
import '../models/exercise_library.dart';
import '../models/muscle.dart';
import '../models/saved_muscles.dart';
import '../models/workout.dart';
import '../theme.dart';
import 'confirm_dialog.dart';
import 'ui.dart';

/// Slides up from the bottom so the user can pick a preset exercise or make a
/// custom one. Returns the new Exercise, or null if they close it.
Future<Exercise?> showAddExerciseSheet(BuildContext context) {
  return showModalBottomSheet<Exercise>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => const _AddExerciseSheet(),
  );
}

/// The category of exercises the user made, and the tab that lists them all.
const _yours = 'Your exercises';
const _yoursTab = 'Yours';
const _allTab = 'All';
const _cardioTab = 'Cardio';
const _holdTab = 'Isometric';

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
  bool _isCardio = false; // logged by time, and muscles are optional
  bool _isHold = false; // each set has a time instead of reps

  /// Maps each "Your exercises" entry to its original (lowercased) name, so
  /// edits and removals are stored against the name used in past workouts.
  final Map<PresetExercise, String> _keyOf = {};

  /// Everything we can suggest: exercises you've logged before + the presets.
  List<PresetExercise> _known = [];

  final _searchController = TextEditingController();
  String _query = '';

  /// The group being shown: a body area, [_yoursTab] or [_allTab].
  late String _tab = _keyOf.isEmpty ? _allTab : _yoursTab;
  bool _custom = false;
  bool _autofilled = false; // true right after a suggestion was tapped
  String? _editingKey; // set while editing one of "Your exercises"
  bool _addAfterEdit = false; // it was tapped, but had no muscles yet

  @override
  void initState() {
    super.initState();
    _known = _buildKnown();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _searchController.dispose();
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

      final edit = _store.exerciseEdits[key];
      final shownName = titleCase(edit?['name'] as String? ?? name);
      final target = edit != null
          ? parseSavedMuscles(shownName, edit['primary'], edit['secondary'])
          : targetOf(e);
      final candidate = PresetExercise(
        shownName,
        _yours,
        target?.primary ?? const [],
        target?.secondary ?? const [],
        edit?['cardio'] as bool? ??
            isCardio(edit == null ? e : Exercise(shownName)),
        edit?['hold'] as bool? ?? e.hold,
      );
      final existing = mine[key];
      // Prefer a copy that has muscles or is cardio.
      if (existing == null || (!_isComplete(existing) && _isComplete(candidate))) {
        mine[key] = candidate;
        _keyOf[candidate] = key;
      }
    }

    final sorted = mine.values.toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return [...sorted, ...kPresetExercises];
  }

  /// Every exercise needs a main muscle, unless it's cardio.
  static bool _isComplete(PresetExercise p) => p.primary.isNotEmpty || p.cardio;

  /// The groups [p] is listed under. Presets have one, and holds are also with
  /// the other holds. Your own exercises are in every area they mainly work.
  Set<String> _groupsOf(PresetExercise p) => {
        if (p.category != _yours)
          p.category
        else ...[
          for (final m in p.primary) m.region.label,
          if (p.cardio) _cardioTab,
        ],
        if (p.hold) _holdTab,
      };

  /// Exercises whose name matches [query]: names that START with it first, then
  /// names that merely contain it. With [andMuscles], exercises for a matching
  /// muscle or body area come last.
  List<PresetExercise> _matching(String query, {bool andMuscles = false}) {
    final q = query.trim().toLowerCase();
    final starts = <PresetExercise>[];
    final contains = <PresetExercise>[];
    final muscles = <PresetExercise>[];
    for (final p in _known) {
      final n = p.name.toLowerCase();
      if (n.startsWith(q)) {
        starts.add(p);
      } else if (n.contains(q)) {
        contains.add(p);
      } else if (andMuscles &&
          [..._groupsOf(p), for (final m in p.primary) m.label]
              .any((name) => name.toLowerCase().contains(q))) {
        muscles.add(p);
      }
    }
    return [...starts, ...contains, ...muscles];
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
      _addAfterEdit = false;
      _editingKey = null;
      _autofilled = false;
      _nameController.text = titleCase(name);
    });
  }

  /// Opens the custom form pre-filled with one of "Your exercises".
  void _startEdit(PresetExercise p, {bool thenAdd = false}) {
    setState(() {
      _custom = true;
      _addAfterEdit = thenAdd;
      _editingKey = _keyOf[p];
      _autofilled = true;
      _nameController.text = p.name;
      _main
        ..clear()
        ..addAll(p.primary);
      _helping
        ..clear()
        ..addAll(p.secondary);
      _isCardio = p.cardio;
      _isHold = p.hold;
    });
  }

  /// Leaves the custom form (back arrow), clearing it if we were editing.
  void _leaveCustom() {
    setState(() {
      if (_editingKey != null) {
        _nameController.clear();
        _main.clear();
        _helping.clear();
        _isCardio = false;
        _isHold = false;
      }
      _custom = false;
      _editingKey = null;
    });
  }

  void _saveEdit() {
    final key = _editingKey;
    if (key == null) return;
    _store.editExercise(
      key,
      titleCase(_nameController.text.trim()),
      _main.map((m) => m.name).toList(),
      _helping.map((m) => m.name).toList(),
      cardio: _isCardio,
      hold: _isHold,
    );
    if (_addAfterEdit) return Navigator.pop(context, _fromForm());
    setState(() {
      _known = _buildKnown();
      _custom = false;
      _editingKey = null;
      _nameController.clear();
      _main.clear();
      _helping.clear();
      _isCardio = false;
      _isHold = false;
    });
  }

  /// The exercise typed into the custom form.
  Exercise _fromForm() => Exercise(
        titleCase(_nameController.text.trim()),
        primary: _main.toList(),
        secondary: _helping.toList(),
        cardio: _isCardio,
        hold: _isHold,
        bodyweight: _isHold,
      );

  Future<void> _delete(PresetExercise p) async {
    final key = _keyOf[p];
    if (key == null) return;
    final ok = await confirmDelete(
      context,
      title: 'Remove exercise?',
      message: '"${p.name}" will be removed from your list. '
          'Past workouts that used it are not changed.',
      action: 'Remove',
    );
    if (!ok || !mounted) return;
    _store.hideExercise(key);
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
      _isCardio = p.cardio;
      _isHold = p.hold;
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
        // The 48 pixel drag handle sits above this.
        height: math.min(screenHeight * 0.82, screenHeight - inset - 96),
        child: _custom ? _buildCustom(context) : _buildPresets(context),
      ),
    );
  }

  /// The main muscles in white, with helper muscles after a "+" in grey.
  Widget _muscleSummary(PresetExercise p) {
    if (p.primary.isEmpty) {
      return Text(p.cardio ? 'Cardio' : 'Tap to choose its muscles',
          style: const TextStyle(color: kMuted));
    }
    return Text.rich(TextSpan(children: [
      if (p.cardio)
        const TextSpan(text: 'Cardio · ', style: TextStyle(color: kMuted)),
      if (p.hold)
        const TextSpan(text: 'Hold · ', style: TextStyle(color: kMuted)),
      TextSpan(
        text: p.primary.map((m) => m.label).join(' · '),
        style: const TextStyle(color: Color(0xFFDDE3EA)),
      ),
      if (p.secondary.isNotEmpty)
        TextSpan(
          text: '  +  ${p.secondary.map((m) => m.label).join(' · ')}',
          style: const TextStyle(color: kMuted),
        ),
    ]));
  }

  // ---- preset list ---------------------------------------------------------

  Widget _buildPresets(BuildContext context) {
    final q = _query.trim();

    final items = <Widget>[
      ListTile(
        leading: const IconBadge(Icons.edit),
        title: Text(q.isEmpty ? 'Custom exercise' : 'Custom exercise: "$q"',
            style: _tileTitle),
        subtitle: const Text('Name it and pick the muscles yourself',
            style: TextStyle(color: kMuted)),
        onTap: () => _startCustom(q),
      ),
    ];

    Widget note(String text) => Padding(
          padding: const EdgeInsets.all(16),
          child: Text(text, style: const TextStyle(color: kMuted)),
        );

    if (q.isNotEmpty) {
      // Searching looks through every group, best matches first.
      final matches = _matching(q, andMuscles: true);
      items.addAll(matches.map(_exerciseTile));
      if (matches.isEmpty) {
        items.add(
            note('No matches. Tap "Custom exercise" above to create it.'));
      }
    } else if (_tab == _allTab) {
      String? lastCategory;
      for (final p in _known) {
        if (p.category != lastCategory) {
          lastCategory = p.category;
          items.add(Padding(
            padding: const EdgeInsets.fromLTRB(16, 22, 16, 6),
            child: Text(
              p.category,
              style: TextStyle(
                color: _groupColor(p.category, asLabel: true),
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
          ));
        }
        items.add(_exerciseTile(p));
      }
    } else {
      final shown = _known.where((p) => _tab == _yoursTab
          ? p.category == _yours
          : _groupsOf(p).contains(_tab));
      items.addAll(shown.map(_exerciseTile));
      if (shown.isEmpty) {
        items.add(note('Exercises you make yourself show up here and in the '
            'group they belong to.'));
      }
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 8, 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Add exercise',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
              ),
              IconButton(
                tooltip: 'Close',
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'Search exercises or muscles',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear search',
                      icon: const Icon(Icons.close),
                      onPressed: () => setState(() {
                        _searchController.clear();
                        _query = '';
                      }),
                    ),
            ),
            onChanged: (v) => setState(() => _query = v),
          ),
        ),
        // Searching covers every group, so the tabs make room for the results.
        if (q.isEmpty) _tabs(),
        Expanded(
          // A new list for each tab, so it starts at the top.
          child: ListView(
            key: ValueKey(q.isEmpty ? _tab : ''),
            children: items,
          ),
        ),
      ],
    );
  }

  /// The color of a body area's exercises, or null for any other group.
  static Color? _groupColor(String name, {bool asLabel = false}) {
    if (name == _cardioTab) {
      return asLabel ? asText(kCardioColor) : kCardioColor;
    }
    for (final region in BodyRegion.values) {
      if (region.label != name) continue;
      final color = regionColor(region);
      return asLabel ? asText(color) : color;
    }
    return null;
  }

  /// Three rows of tabs, so every group is one tap away without scrolling.
  Widget _tabs() {
    final areas = [for (final region in BodyRegion.values) region.label];
    final rows = [
      [_yoursTab, ...areas.take(3)],
      areas.skip(3),
      [_cardioTab, _holdTab, _allTab],
    ];
    Widget tab(String name) {
      final selected = name == _tab;
      final color = _groupColor(name);
      return Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 3),
          child: Semantics(
            selected: selected,
            child: TextButton(
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                minimumSize: const Size(0, 40),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                foregroundColor: selected
                    ? textOn(color ?? Colors.white)
                    : (color == null ? Colors.white : asText(color)),
                backgroundColor: selected
                    ? color ?? Colors.white
                    : color?.withValues(alpha: 0.2) ?? kSurfaceHigh,
              ),
              onPressed: () => setState(() => _tab = name),
              child: FittedBox(fit: BoxFit.scaleDown, child: Text(name)),
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(13, 8, 13, 4),
      child: Column(
        children: [
          for (final names in rows)
            Row(children: [for (final name in names) tab(name)]),
        ],
      ),
    );
  }

  static const _tileTitle =
      TextStyle(fontSize: 16, fontWeight: FontWeight.w600);

  Widget _exerciseTile(PresetExercise p) {
    final isMine = _keyOf.containsKey(p); // only "Your exercises" can be changed
    // Matches the tab it's in, or its own group in the mixed lists.
    final color = (_query.trim().isEmpty ? _groupColor(_tab) : null) ??
        _groupColor(p.category) ??
        (p.cardio ? kCardioColor : areaColor(p.primary.firstOrNull));
    return ListTile(
      leading: IconBadge(
          p.cardio
              ? Icons.directions_run
              : p.hold
                  ? Icons.timer_outlined
                  : Icons.fitness_center,
          color: color),
      title: Text(p.name, style: _tileTitle),
      subtitle: _muscleSummary(p),
      onTap: () => _isComplete(p)
          ? Navigator.pop(context, p.toExercise())
          : _startEdit(p, thenAdd: true),
      trailing: !isMine
          ? null
          : PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert, color: kMuted),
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
                    style: const TextStyle(color: kMuted, fontSize: 13)),
              ),
            ],
          ),
        );

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      decoration: BoxDecoration(
        border: Border.all(color: kLine),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Key',
              style: TextStyle(
                  color: kMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.bold)),
          row(kBlue, 'Tap once: primary (the main muscle worked)'),
          row(kGreen, 'Tap twice: secondary (a helping muscle)'),
          row(kLine, 'Tap a third time: clear it'),
        ],
      ),
    );
  }

  Widget _suggestionList(List<PresetExercise> suggestions) => Container(
        decoration: BoxDecoration(
          border: Border.all(color: kLine),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(12, 8, 12, 0),
              child: Text(
                'Suggestions · tap to autofill',
                style: TextStyle(color: kMuted, fontSize: 12),
              ),
            ),
            for (final p in suggestions)
              ListTile(
                dense: true,
                leading: Icon(
                  p.category == _yours
                      ? Icons.history
                      : Icons.fitness_center,
                  size: 18,
                  color: kMuted,
                ),
                title: Text(p.name),
                subtitle: _muscleSummary(p),
                onTap: () => _autofill(p),
              ),
          ],
        ),
      );

  List<Widget> _typePicker() => [
        Text('Type', style: Theme.of(context).textTheme.titleMedium),
        const Text(
          'Choose Cardio to log time and pauses instead of sets, or Isometric '
          'to log how long you hold each set instead of reps.',
          style: TextStyle(color: kMuted),
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 8,
          children: [
            ActionChip(
              avatar: Icon(Icons.directions_run,
                  size: 18,
                  color: _isCardio ? Colors.white : asText(kCardioColor)),
              label: const Text(_cardioTab),
              backgroundColor: _isCardio ? kCardioColor : null,
              labelStyle: TextStyle(
                color: Colors.white,
                fontWeight: _isCardio ? FontWeight.w600 : null,
              ),
              onPressed: () => setState(() {
                _isCardio = !_isCardio;
                _isHold = false;
              }),
            ),
            ActionChip(
              avatar: Icon(Icons.timer_outlined,
                  size: 18, color: _isHold ? Colors.black : kBlue),
              label: const Text(_holdTab),
              backgroundColor: _isHold ? kBlue : null,
              labelStyle: TextStyle(
                color: _isHold ? Colors.black : Colors.white,
                fontWeight: _isHold ? FontWeight.w600 : null,
              ),
              onPressed: () => setState(() {
                _isHold = !_isHold;
                _isCardio = false;
              }),
            ),
          ],
        ),
      ];

  List<Widget> _musclePicker() => [
        Text(_isCardio ? 'Muscles worked (optional)' : 'Muscles worked',
            style: Theme.of(context).textTheme.titleMedium),
        const Text(
          'Tap a muscle once for primary, twice for secondary.',
          style: TextStyle(color: kMuted),
        ),
        for (final region in BodyRegion.values) ...[
          const SizedBox(height: 12),
          Text(region.label,
              style: TextStyle(
                  color: asText(regionColor(region)),
                  fontSize: 13,
                  fontWeight: FontWeight.w700)),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [for (final m in region.muscles) _muscleChip(m)],
          ),
        ],
      ];

  Widget _buildCustom(BuildContext context) {
    final editing = _editingKey != null;
    // What still has to be filled in, or null if it can be added.
    final missing = _nameController.text.trim().isEmpty
        ? 'Give the exercise a name.'
        : _main.isEmpty && !_isCardio
            ? 'Choose at least one primary muscle, or Cardio.'
            : null;
    final suggestions = (_autofilled || editing)
        ? const <PresetExercise>[]
        : _suggestions(_nameController.text);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            IconButton(
              tooltip: 'Back',
              icon: const Icon(Icons.arrow_back),
              onPressed: _leaveCustom,
            ),
            Text(
              editing ? 'Edit exercise' : 'Custom exercise',
              style: Theme.of(context).textTheme.titleLarge,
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
          ),
          onChanged: (_) => setState(() => _autofilled = false),
        ),
        if (suggestions.isNotEmpty) ...[
          const SizedBox(height: 8),
          _suggestionList(suggestions),
        ],
        const SizedBox(height: 16),
        ..._typePicker(),
        const SizedBox(height: 16),
        ..._musclePicker(),
        const SizedBox(height: 16),
        _muscleKey(),
        const SizedBox(height: 24),
        if (missing != null) ...[
          Text(missing,
              textAlign: TextAlign.center,
              style: const TextStyle(color: kOrange)),
          const SizedBox(height: 10),
        ],
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: kBlue,
            foregroundColor: Colors.black,
            padding: const EdgeInsets.symmetric(vertical: 16),
          ),
          onPressed: missing == null
              ? () {
                  if (editing) return _saveEdit();
                  // Re-adding a removed exercise brings it back to the list.
                  _store.unhideExercise(_nameController.text);
                  Navigator.pop(context, _fromForm());
                }
              : null,
          child: Text(!editing
              ? 'Add exercise'
              : _addAfterEdit
                  ? 'Save and add'
                  : 'Save changes'),
        ),
      ],
    );
  }
}