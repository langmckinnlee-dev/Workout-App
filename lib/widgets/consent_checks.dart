import 'package:material_ui/material_ui.dart';

import '../legal/legal_text.dart';
import '../screens/legal_page.dart';

/// The boxes someone has to tick themselves before LiftLog stores anything.
class ConsentChecks extends StatefulWidget {
  const ConsentChecks({super.key, required this.onChanged});

  /// Called with true once every box is ticked.
  final ValueChanged<bool> onChanged;

  @override
  State<ConsentChecks> createState() => _ConsentChecksState();
}

class _ConsentChecksState extends State<ConsentChecks> {
  bool _terms = false;
  bool _health = false;

  Widget _box(String text, bool value, ValueChanged<bool> set) =>
      CheckboxListTile(
        value: value,
        onChanged: (v) {
          setState(() => set(v ?? false));
          widget.onChanged(_terms && _health);
        },
        title: Text(text, style: const TextStyle(fontSize: 14, height: 1.35)),
        controlAffinity: ListTileControlAffinity.leading,
        contentPadding: EdgeInsets.zero,
      );

  @override
  Widget build(BuildContext context) => Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _box(kAgreeTerms, _terms, (v) => _terms = v),
            _box(kAgreeHealth, _health, (v) => _health = v),
            Wrap(
              alignment: WrapAlignment.center,
              children: [
                for (final doc in kLegalDocuments)
                  TextButton(
                    onPressed: () => openLegal(context, doc),
                    child: Text(doc.title),
                  ),
              ],
            ),
          ],
        ),
      );
}
