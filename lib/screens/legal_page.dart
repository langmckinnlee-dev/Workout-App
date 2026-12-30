import 'package:material_ui/material_ui.dart';

import '../legal/legal_text.dart';
import '../theme.dart';
import '../widgets/ui.dart';

Future<void> openLegal(BuildContext context, LegalDocument doc) =>
    Navigator.push(
        context, MaterialPageRoute(builder: (_) => LegalPage(doc)));

/// Shows the privacy policy or the terms.
class LegalPage extends StatelessWidget {
  const LegalPage(this.doc, {super.key});

  final LegalDocument doc;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: PageAppBar(doc.title),
        body: PageBody(
          child: SelectionArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
              children: [
                const Text('Last changed $kLegalUpdated',
                    style: TextStyle(color: kMuted)),
                for (final (heading, paragraphs) in doc.sections) ...[
                  const SizedBox(height: 24),
                  Semantics(
                    header: true,
                    child: Text(heading,
                        style: Theme.of(context).textTheme.titleLarge),
                  ),
                  for (final p in paragraphs)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        p.startsWith('- ') ? '•  ${p.substring(2)}' : p,
                        style: const TextStyle(fontSize: 16, height: 1.5),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
      );
}

/// Opens each of the legal texts, with [more] buttons after them.
class LegalLinks extends StatelessWidget {
  const LegalLinks({super.key, this.more = const []});

  final List<Widget> more;

  @override
  Widget build(BuildContext context) => Wrap(
        alignment: WrapAlignment.center,
        children: [
          for (final doc in kLegalDocuments)
            TextButton(
              onPressed: () => openLegal(context, doc),
              child: Text(doc.title),
            ),
          ...more,
        ],
      );
}
