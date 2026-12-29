// The privacy policy and terms. The app shows them, and the web pages
// web/privacy.html and web/terms.html are made from them. After a change, run:
//
//   dart run tool/legal_pages.dart
//
// This has to stay true: if the app starts to store something new, or uses
// another service, change the policy and raise [kLegalVersion].

/// Who runs LiftLog and how to reach them. Everyone can see these.
/// While the name is blank, only the email is shown. Some countries' laws want
/// a name too.
const kOperatorName = '';
const kContactEmail = 'liftloginform@gmail.com';

const kLegalUpdated = 'December 29, 2026';

/// Raise this after an important change, and everyone is asked to agree again.
const kLegalVersion = 2;

const kMinimumAge = 13;

const kContact = kOperatorName == ''
    ? 'For questions about LiftLog or your information, email $kContactEmail'
    : 'LiftLog is run by $kOperatorName. Contact: $kContactEmail';

/// The two things people agree to. Kept apart, because agreeing to store
/// health information should be its own choice.
const kAgreeTerms = 'I am $kMinimumAge or older, and I agree to the Terms of '
    'Service.';
const kAgreeHealth = 'I agree that LiftLog stores the workouts, water and body '
    'weight I enter, as the Privacy Policy describes.';

class LegalDocument {
  const LegalDocument(this.title, this.file, this.sections);

  final String title;

  /// Its web page, inside the web folder.
  final String file;

  /// Headings with their paragraphs. A paragraph starting with "- " is an item
  /// in a list.
  final List<(String, List<String>)> sections;
}

const kPrivacyPolicy = LegalDocument('Privacy Policy', 'privacy.html', [
  (
    'In short',
    [
      'LiftLog stores what you log so it can show it back to you. There are no '
          'ads and no analytics, and your information is not sold. Other '
          'people only see your workouts if you turn on sharing with friends. '
          'In Settings you can copy your log, or delete everything.',
    ]
  ),
  ('Contact', [kContact]),
  (
    'What is stored',
    [
      '- From your Google account when you sign in: your name, email address, '
          'the address of your profile picture, and an ID.',
      '- What you log: exercises, sets, weights, reps, times, distances, how '
          'hard it felt, your notes, and glasses of water.',
      '- Your body weight on each day you enter it, only if you do.',
      '- Your settings, routines and custom exercises, and when you agreed to '
          'this policy.',
      '- If you turn on sharing: the name you choose, your friend code, who '
          'your friends are, and your challenges and scores.',
      'LiftLog does not ask for your location, contacts, photos or payment '
          'details, and it does not read data from other health apps.',
    ]
  ),
  (
    'Why it is stored',
    [
      'Your Google account is used to sign you in and keep your log separate '
          'from other people\'s. The rest is used to show your history, '
          'records, muscle map and estimates.',
      'Workouts and body weight can say something about your health, so they '
          'are only stored if you agree. You can take that back at any time by '
          'deleting your account.',
      'The person who runs LiftLog can reach the database, and only looks at '
          'your information to keep the app working or when you ask for help.',
    ]
  ),
  (
    'Friends and challenges',
    [
      'This is off until you turn it on in Challenges.',
      '- Friends you accept can see the name you chose and your workouts from '
          'the last 30 days: exercises, equipment, sets, weights, reps, times '
          'and distances.',
      '- They cannot see your body weight, water, notes, how hard it felt, '
          'email address or older workouts.',
      '- A friend you have a challenge with can see your score in it. The '
          'scores of past weeks, and who won, are kept until one of you '
          'removes the other.',
      '- Anyone who has your friend code can see the name you chose and ask to '
          'be your friend.',
      'You can remove a friend, give up a challenge or get a new code at any '
          'time. "Stop sharing" deletes the shared copy of your workouts, your '
          'friends and your scores. People may remember or have saved what they '
          'already saw.',
    ]
  ),
  (
    'Who else handles it',
    [
      'Google stores the data and runs the sign-in for LiftLog, through '
          'Firebase and Google Sign-In. The website also loads some scripts '
          'and fonts from Google. This means Google receives technical '
          'details such as your IP address and browser type.',
      'Apart from friends you choose to share with, your information is not '
          'shared with anyone else, unless the law requires it. It may be '
          'stored on Google servers outside your country.',
    ]
  ),
  (
    'Cookies and storage on your device',
    [
      'LiftLog keeps you signed in by storing your login on your device. The '
          'phone app also keeps a copy of your log, so it works without '
          'internet. Google may set its own cookies when you sign in.',
      'All of this is needed for the app to work. There are no advertising or '
          'tracking cookies, so there is no cookie banner. Logging off, or '
          'clearing the site\'s data in your browser, removes your login.',
    ]
  ),
  (
    'How long it is kept',
    [
      'Until you delete it. Google says it keeps sign-in IP addresses for a '
          'few weeks, and removes deleted accounts from its backups within 180 '
          'days.',
    ]
  ),
  (
    'Your choices',
    [
      '- See and correct it: open any workout, or Settings.',
      '- Copy your log, settings, friends, name and email: Settings, then '
          '"Copy my data".',
      '- Stop sharing with friends: Challenges, then the menu at the top.',
      '- Delete it: see below.',
      '- Ask about it or object to how it is used: use the contact details '
          'above. Depending on where you live, you can also complain to your '
          'data protection authority.',
    ]
  ),
  (
    'Deleting your account',
    [
      'Sign in to the app or website, open Settings and choose "Delete my '
          'account". This permanently deletes your workouts, water, body '
          'weight, settings, friends, challenges and account. If you can\'t '
          'sign in, use the contact details above.',
    ]
  ),
  (
    'Children',
    [
      'LiftLog is not for children under $kMinimumAge, or under the age your '
          'country requires to agree to this yourself. If a child has signed '
          'up, get in touch and the account will be deleted.',
    ]
  ),
  (
    'Security',
    [
      'Google encrypts the data while it is sent and stored. No service can '
          'promise perfect security.',
    ]
  ),
  (
    'Changes',
    [
      'The date at the top shows the last change. If something important '
          'changes, the app asks you to agree again.',
    ]
  ),
]);

const kTerms = LegalDocument('Terms of Service', 'terms.html', [
  (
    'Using LiftLog',
    [
      'LiftLog is a workout log. By using it, you agree to these terms. You '
          'must be $kMinimumAge or older, or the age your country requires if '
          'that is higher. If you are under 18, ask a parent or guardian first.',
      kContact,
    ]
  ),
  (
    'It is free',
    [
      'LiftLog costs nothing. It has no purchases, subscriptions, ads or '
          'hidden fees, so there is nothing to refund. If that ever changes, '
          'you will see the price first and nothing is charged unless you '
          'choose it.',
    ]
  ),
  (
    'Not medical advice',
    [
      'The muscle map, recovery, effort and training tips are estimates and '
          'general information. They can be wrong for you, and they are not '
          'medical advice.',
      'Exercise can cause injury. Talk to a doctor before starting if you '
          'have a health condition, are injured or pregnant, or are not sure. '
          'Stop if you feel pain, dizzy or unwell.',
    ]
  ),
  (
    'Your information',
    [
      'What you log is yours. The Privacy Policy explains how it is stored and '
          'how to copy or delete it.',
    ]
  ),
  (
    'Fair use',
    [
      'Do not try to break LiftLog, get into other people\'s accounts, or use '
          'it for anything illegal. Accounts that do can be closed.',
      'With friends, do not pretend to be someone else, use an offensive name '
          'or bother people. You can remove anyone, and report a problem with '
          'the contact details above. Scores come from what people enter, so '
          'they are not checked.',
    ]
  ),
  (
    'No guarantees',
    [
      'LiftLog is provided as it is. It can have mistakes, be unavailable or '
          'stop, and data can be lost, so keep a copy of anything important. '
          'As far as the law allows, the person who runs LiftLog is not liable '
          'for losses from using it. Nothing here limits rights the law gives '
          'you.',
    ]
  ),
  (
    'Stopping',
    [
      'You can stop at any time and delete your account in Settings.',
    ]
  ),
  (
    'Changes',
    [
      'The date at the top shows the last change. If something important '
          'changes, the app asks you to agree again.',
    ]
  ),
]);

const kLegalDocuments = [kPrivacyPolicy, kTerms];

/// [doc] as a web page. It works without signing in or JavaScript.
String legalHtml(LegalDocument doc) {
  String safe(String s) => s
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;');
  final other = kLegalDocuments.firstWhere((d) => d != doc);
  final body = StringBuffer();
  for (final (heading, paragraphs) in doc.sections) {
    body.writeln('  <h2>${safe(heading)}</h2>');
    var inList = false;
    for (final p in paragraphs) {
      final item = p.startsWith('- ');
      if (item != inList) body.writeln(item ? '  <ul>' : '  </ul>');
      inList = item;
      body.writeln(
          item ? '    <li>${safe(p.substring(2))}</li>' : '  <p>${safe(p)}</p>');
    }
    if (inList) body.writeln('  </ul>');
  }
  return '''
<!DOCTYPE html>
<!-- Made from lib/legal/legal_text.dart by tool/legal_pages.dart. -->
<html lang="en">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>${doc.title} - LiftLog</title>
  <link rel="icon" type="image/png" href="favicon.png">
  <style>
    body { background: #0b0f14; color: #fff; margin: 0 auto; padding: 24px;
      max-width: 640px; font: 17px/1.6 system-ui, sans-serif; }
    h2 { margin: 32px 0 4px; font-size: 21px; }
    p { margin: 8px 0; }
    a { color: #40c4ff; }
    .muted { color: #a3afbd; }
  </style>
</head>
<body>
  <p><a href="./">LiftLog</a></p>
  <h1>${doc.title}</h1>
  <p class="muted">Last changed $kLegalUpdated</p>
$body  <p style="margin-top: 32px"><a href="${other.file}">${other.title}</a></p>
</body>
</html>
''';
}
