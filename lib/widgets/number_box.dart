import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// A text box for a number. Going to it selects the number, so typing replaces
/// it. Another tap moves the cursor.
///
/// On an iPhone the browser closes and opens the keyboard when another text box
/// gets the focus, and may lose what is typed. So the boxes on a page trade
/// places there: tapping another one moves the text box that has the keyboard
/// to it, and the browser doesn't notice.
class NumberBox extends StatefulWidget {
  const NumberBox({
    super.key,
    required this.controller,
    required this.label,
    required this.decimal,
    required this.suggested,
    required this.color,
    required this.onChanged,
  });

  final TextEditingController controller;
  final String label;
  final bool decimal;

  /// Nobody typed this number, so every tap selects it.
  final bool suggested;
  final Color color;
  final VoidCallback onChanged;

  @override
  State<NumberBox> createState() => _NumberBoxState();
}

/// A text box that can move to another [NumberBox].
class _Editor {
  final key = GlobalKey();
  final focus = FocusNode();
}

class _NumberBoxState extends State<NumberBox> {
  var _editor = _Editor();
  Offset? _tapOutside;

  /// The box on the same page that has the keyboard.
  static final _focused = ValueNotifier<_NumberBoxState?>(null);

  void _focusChanged() {
    if (_editor.focus.hasFocus) {
      _focused.value = this;
    } else if (_focused.value == this) {
      _focused.value = null;
    }
  }

  @override
  void initState() {
    super.initState();
    _editor.focus.addListener(_focusChanged);
  }

  @override
  void dispose() {
    _editor.focus.removeListener(_focusChanged);
    // Not while everything is being taken down
    if (_focused.value == this) {
      Future.microtask(() {
        if (_focused.value == this) _focused.value = null;
      });
    }
    _editor.focus.dispose();
    super.dispose();
  }

  void _select() => widget.controller.selection = TextSelection(
      baseOffset: 0, extentOffset: widget.controller.text.length);

  /// Trades places with the box that has the keyboard.
  void _takeFrom(_NumberBoxState other) {
    if (!mounted || !other.mounted) return;
    _select();
    final mine = _editor;
    mine.focus.removeListener(_focusChanged);
    other._editor.focus.removeListener(other._focusChanged);
    setState(() => _editor = other._editor);
    other.setState(() => other._editor = mine);
    _editor.focus.addListener(_focusChanged);
    mine.focus.addListener(other._focusChanged);
    _focused.value = this;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.findRenderObject()?.showOnScreen(
          duration: const Duration(milliseconds: 100));
    });
  }

  /// Only a tap closes the keyboard, not scrolling.
  void _tapUpOutside(PointerUpEvent event) {
    final from = _tapOutside;
    _tapOutside = null;
    if (from != null && (event.position - from).distance < kTouchSlop) {
      _editor.focus.unfocus();
    }
  }

  void _tapDownOutside(PointerDownEvent event) {
    if (event.kind == PointerDeviceKind.touch) {
      _tapOutside = event.position;
    } else {
      _editor.focus.unfocus();
    }
  }

  Widget _textField() => TextField(
        key: _editor.key,
        focusNode: _editor.focus,
        controller: widget.controller,
        // The same for all boxes, or the keyboard would change in between.
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [
          if (!widget.decimal) FilteringTextInputFormatter.digitsOnly,
        ],
        style: TextStyle(
          color: widget.color,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
        decoration: InputDecoration(isDense: true, labelText: widget.label),
        onTap: () {
          if (widget.suggested || !_editor.focus.hasFocus) _select();
        },
        onTapOutside: _tapDownOutside,
        onTapUpOutside: _tapUpOutside,
        onChanged: (_) => widget.onChanged(),
      );

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
        valueListenable: _focused,
        builder: (context, focused, _) {
          final other = defaultTargetPlatform == TargetPlatform.iOS &&
                  focused != this &&
                  focused != null &&
                  focused.mounted &&
                  ModalRoute.of(focused.context) == ModalRoute.of(context) &&
                  // Screen readers have a text box for each one.
                  !SemanticsBinding.instance.semanticsEnabled
              ? focused
              : null;
          return TextFieldTapRegion(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: other == null ? null : () => _takeFrom(other),
              child: IgnorePointer(ignoring: other != null, child: _textField()),
            ),
          );
        },
      );
}
