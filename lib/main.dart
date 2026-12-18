import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';

import 'risk.dart';
import 'advice.dart';
import 'report.dart';

const ink = Color(0xff082550),
    blue = Color(0xff005cca),
    ice = Color(0xffe0f4ff),
    mint = Color(0xff007359),
    red = Color(0xffad3037),
    grey = Color(0xff536987);
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(Shield(await Engine.load()));
}

class Shield extends StatelessWidget {
  const Shield(this.engine, {super.key});
  final Engine engine;
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Paytm Shield AI',
    theme: ThemeData(
      fontFamily: 'Roboto',
      fontFamilyFallback: const ['Hindi', 'Telugu'],
      colorScheme: ColorScheme.fromSeed(seedColor: blue, primary: blue),
      scaffoldBackgroundColor: const Color(0xfff1f6fc),
      inputDecorationTheme: const InputDecorationTheme(
        border: OutlineInputBorder(),
      ),
    ),
    home: Demo(engine),
  );
}

enum View {
  home,
  checkout,
  before,
  review,
  receipt,
  stopped,
  draft,
  scan,
  metrics,
}

class Demo extends StatefulWidget {
  const Demo(this.engine, {super.key});
  final Engine engine;
  @override
  State<Demo> createState() => _DemoState();
}

class _DemoState extends State<Demo> {
  final stack = [View.home];
  View get view => stack.last;
  final speech = FlutterTts();
  int language = 0, voiceId = 0;
  final input = TextEditingController();
  String? scan;
  String link = '', id = '', outcome = '', timestamp = '';
  bool include = false, verified = false, baseline = false;
  Payment p = scenarios.values.first();
  Engine get engine => widget.engine;
  Review get risk => engine.assess(p);
  String get money =>
      '₹${p.amount.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d\d)*\d{3}$)'), (m) => '${m[1]},')}';
  void toast(String s) {
    if (mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(s)));
    }
  }

  Future<void> stop() async {
    voiceId++;
    try {
      await speech.stop();
    } catch (_) {
      return;
    }
  }

  Future<void> listen(String s) async {
    await stop();
    if (!mounted) return;
    final token = voiceId;
    final fallback = [
      'Voice unavailable. Read the warning above.',
      'आवाज़ उपलब्ध नहीं है। ऊपर दी गई चेतावनी पढ़ें।',
      'ఆడియో అందుబాటులో లేదు. పైన ఉన్న హెచ్చరిక చదవండి.',
    ][language];
    try {
      final ok = await speech.setLanguage(
        ['en-IN', 'hi-IN', 'te-IN'][language],
      );
      if (!mounted || voiceId != token) return;
      if (ok != 1 || await speech.speak(s) != 1) {
        if (mounted && voiceId == token) toast(fallback);
      }
    } catch (_) {
      if (mounted && voiceId == token) toast(fallback);
    }
  }

  @override
  void dispose() {
    stop();
    input.dispose();
    super.dispose();
  }

  void go(View? next) {
    stop();
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      verified = false;
      if (next == View.home) {
        stack.clear();
        input.clear();
        scan = null;
        link = '';
        p = scenarios.values.first();
      }
      if (next == null) {
        if (stack.length > 1) stack.removeLast();
      } else {
        stack.add(next);
      }
    });
  }

  void choose(String s) {
    p = scenarios[s]!();
    go(View.checkout);
  }

  void finish(String status, {bool demo = false}) {
    baseline = demo;
    final now = DateTime.now();
    timestamp = now.toIso8601String();
    id = 'DEMO-${now.microsecondsSinceEpoch}';
    outcome = status;
    include = false;
    stack.removeRange(1, stack.length);
    go(status == 'Cancelled' ? View.stopped : View.receipt);
  }

  String get draft =>
      '''PAYTM SHIELD AI    /    DEMO
${outcome == 'Cancelled'
          ? 'Attempted scam'
          : outcome == 'Unsettled'
          ? 'Debit dispute'
          : 'Suspected fraud'}    •    No report filed

$id
Local time    $timestamp
Recipient    ${p.name}  (${p.address})
Amount    $money
Status    $outcome

01    Checkout
${baseline ? 'Unprotected simulation. Retrospective assessment' : 'Shield review'} • ${risk.label} (${risk.score}/100)
${risk.reasons.join('\n')}

02    Action requested
${outcome == 'Cancelled'
          ? 'Review the attempted transfer. No funds moved.'
          : outcome == 'Unsettled'
          ? 'Recipient unpaid. Please trace the debit and check reversal status.'
          : 'Please investigate the simulated transfer and advise on recovery.'}
${include ? '\nUser-supplied text (unverified)\n${p.text}\nEnd of supplied text\n' : ''}
Simulated details only. No transaction or complaint was submitted.''';

  Widget txt(
    String s, [
    double size = 15,
    Color color = ink,
    FontWeight w = FontWeight.w500,
  ]) => Text(
    s,
    style: TextStyle(fontSize: size, fontWeight: w, color: color, height: 1.35),
  );
  Widget title(String s) => txt(s, 24, ink, FontWeight.w800);
  Widget gap([double n = 12]) => SizedBox(height: n);
  Widget box(List<Widget> children, [Color color = Colors.white]) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(19),
    margin: const EdgeInsets.only(bottom: 13),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(22),
    ),
    child: Material(
      type: MaterialType.transparency,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    ),
  );
  Widget button(String s, VoidCallback? fn, [bool alt = false]) => Padding(
    padding: const EdgeInsets.only(bottom: 9),
    child: SizedBox(
      width: double.infinity,
      child: FilledButton(
        onPressed: fn,
        style: FilledButton.styleFrom(
          backgroundColor: alt ? Colors.white : blue,
          foregroundColor: alt ? blue : Colors.white,
          minimumSize: const Size(0, 54),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: Text(
          s,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
      ),
    ),
  );
  Widget toggle(String s, bool value, ValueChanged<bool> fn) => SwitchListTile(
    contentPadding: EdgeInsets.zero,
    title: txt(s),
    value: value,
    onChanged: (v) => setState(() => fn(v)),
  );
  Widget row(IconData icon, String label, String sub, VoidCallback tap) =>
      ListTile(
        contentPadding: EdgeInsets.zero,
        leading: CircleAvatar(
          backgroundColor: ice,
          child: Icon(icon, color: blue),
        ),
        title: txt(label, 16, ink, FontWeight.bold),
        subtitle: txt(sub, 13, grey),
        trailing: const Icon(Icons.chevron_right),
        onTap: tap,
      );
  List<Widget> home() => [
    box([
      txt(
        'PAYMENT SIMULATOR    /    01',
        12,
        const Color(0xff77ddff),
        FontWeight.bold,
      ),
      gap(),
      txt('One payment.\nTwo endings.', 31, Colors.white, FontWeight.w800),
      gap(),
      txt('₹48,000 to Cyber Officer', 18, Colors.white),
      gap(5),
      txt('Unknown caller  •  Screen sharing', 14, ice),
      gap(20),
      button(
        'Try the digital arrest demo',
        () => choose('Digital arrest'),
        true,
      ),
    ], ink),
    box([
      row(
        Icons.document_scanner_outlined,
        'Scam scanner',
        'Check a message or payment link',
        () => go(View.scan),
      ),
      row(
        Icons.insights,
        'Model lab',
        'Test results and live timing',
        () => go(View.metrics),
      ),
    ]),
    title('More scenarios'),
    gap(),
    box([
      for (final s in scenarios.keys.skip(1))
        row(
          s == 'Custom payment'
              ? Icons.tune
              : Icons.account_balance_wallet_outlined,
          s,
          '${scenarios[s]!().name}  •  ₹${scenarios[s]!().amount}',
          () => choose(s),
        ),
    ]),
    txt('Team Paisa Vasul  /  Build for India AI', 13, grey),
  ];
  Widget field(
    String name,
    String value,
    ValueChanged<String> fn, {
    bool number = false,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: TextFormField(
      initialValue: value,
      decoration: InputDecoration(labelText: name),
      maxLines: number ? 1 : 3,
      minLines: 1,
      inputFormatters: [
        if (number) FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(
          number
              ? 7
              : name == 'Recipient'
              ? 50
              : 3000,
        ),
      ],
      keyboardType: number ? TextInputType.number : TextInputType.text,
      onChanged: (v) => setState(() => fn(v)),
    ),
  );
  List<Widget> checkout() {
    final valid = p.amount > 0 && p.usual > 0 && p.name.isNotEmpty;
    return [
      box([
        txt('PAYING    /    ${p.fresh ? 'NEW PAYEE' : 'SAVED PAYEE'}', 12, ice),
        gap(5),
        txt(p.name, 21, Colors.white),
        txt(money, 36, Colors.white, FontWeight.w800),
      ], ink),
      button('Review with Shield', valid ? () => go(View.review) : null),
      button(
        'Simulate without Shield',
        valid ? () => go(View.before) : null,
        true,
      ),
      box([
        txt('Simulated signals', 18, ink, FontWeight.bold),
        if (p.text.isNotEmpty) ...[
          gap(6),
          txt(
            p.text.length > 150 ? "${p.text.substring(0, 150)}…" : p.text,
            14,
            grey,
          ),
        ],
        toggle('Use demo device signals', p.consent, (v) => p.consent = v),
        if (p.consent) ...[
          toggle('Unknown call', p.call, (v) => p.call = v),
          toggle('Screen sharing', p.share, (v) => p.share = v),
          toggle('Suspicious link', p.link, (v) => p.link = v),
        ] else
          txt(
            'Off by default. Enable to include the scenario’s call, sharing and link flags. No device monitoring.',
            14,
            grey,
          ),
      ]),
      box([
        title('Edit payment'),
        gap(18),
        field('Recipient', p.name, (v) => p.name = v.trim()),
        field(
          'Amount in rupees',
          p.amount.toString(),
          (v) => p.amount = int.tryParse(v) ?? 0,
          number: true,
        ),
        field(
          'Usual amount',
          p.usual.toString(),
          (v) => p.usual = int.tryParse(v) ?? 0,
          number: true,
        ),
        field('Message for local analysis', p.text, (v) => p.text = v),
        toggle('New recipient', p.fresh, (v) => p.fresh = v),
        toggle('Rapid payments', p.rapid, (v) => p.rapid = v),
        toggle('New device', p.device, (v) => p.device = v),
        toggle('Simulate failed debit', p.failed, (v) => p.failed = v),
      ]),
      if (!valid) txt('Enter a name and positive amounts.', 15, red),
      button('Review changes', valid ? () => go(View.review) : null),
    ];
  }

  Widget voice(String tag, [bool sharing = false]) {
    final body = warning(tag, language, sharing);
    return box([
      txt(body, 17),
      gap(),
      Wrap(
        spacing: 6,
        children: [
          for (int i = 0; i < 3; i++)
            ChoiceChip(
              label: Text(
                ['English', 'हिन्दी', 'తెలుగు'][i],
                style: TextStyle(fontFamily: ['Roboto', 'Hindi', 'Telugu'][i]),
              ),
              selected: i == language,
              onSelected: (_) {
                stop();
                setState(() => language = i);
              },
            ),
        ],
      ),
      TextButton.icon(
        onPressed: () => listen(body),
        icon: const Icon(Icons.volume_up),
        label: Text(['Listen', 'सुनें', 'వినండి'][language]),
      ),
    ]);
  }

  Widget decision(Review r) {
    final confidence = r.message.confidence;
    final call = p.consent && p.call;
    final sharing = r.hold;
    return box([
      ExpansionTile(
        tilePadding: EdgeInsets.zero,
        title: txt('How AI made this decision', 16, ink, FontWeight.bold),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          txt('Random Forest • ${r.model}/100'),
          if (p.text.trim().isEmpty)
            txt('No message supplied')
          else ...[
            txt('Message • ${r.message.tag}'),
            txt(confidence == null
                ? 'No matching terms'
                : 'Top class confidence • ${(confidence * 100).toStringAsFixed(1)}% (40% cutoff)'),
          ],
          gap(),
          txt('Minimum scores from safety rules', 15, ink, FontWeight.bold),
          if (r.floors.isEmpty) txt('None applied'),
          for (final rule in r.floors.entries)
            txt('${rule.key} • ${rule.value}'),
          gap(),
          txt('Highest score wins • ${r.score}/100'),
          if (call || sharing) ...[
            gap(),
            txt('What if we change the simulation?', 15, ink, FontWeight.bold),
            if (call)
              txt('Without unknown call • ${engine.assess(p, removeCall: true).score}/100'),
            if (sharing)
              txt('Without sharing • ${engine.assess(p, removeSharing: true).score}/100'),
            if (call && sharing)
              txt('Without both • ${engine.assess(p, removeCall: true, removeSharing: true).score}/100'),
            txt('Other inputs stay fixed. This preview leaves checkout unchanged.', 13, grey),
          ],
          gap(),
        ],
      ),
    ]);
  }

  List<Widget> review() {
    final r = risk;
    final color = r.score >= 70
        ? red
        : r.score >= 40
        ? const Color(0xff965100)
        : mint;
    return [
      box([
        Row(
          children: [
            SizedBox.square(
              dimension: 78,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox.expand(
                    child: CircularProgressIndicator(
                      value: r.score / 100,
                      strokeWidth: 7,
                      color: color,
                      backgroundColor: ice,
                    ),
                  ),
                  txt('${r.score}', 26, color, FontWeight.w800),
                ],
              ),
            ),
            const SizedBox(width: 18),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  txt(
                    '${r.level.toUpperCase()}   /   100',
                    13,
                    color,
                    FontWeight.bold,
                  ),
                  title(r.label),
                ],
              ),
            ),
          ],
        ),
        gap(20),
        txt('$money to ${p.name}', 18),
        gap(6),
        txt('Model + safety rules • Demo score, not a probability', 13, grey),
      ]),
      if (r.message.tag == 'Unknown' && p.text.trim().isNotEmpty)
        box([txt('Message inconclusive. The text model cannot establish safety. Verify independently.', 16, red)]),
      if (r.score >= 40) voice(r.label, r.hold),
      button(
        [
          'Cancel payment',
          'भुगतान रद्द करें',
          'చెల్లింపు రద్దు చేయండి',
        ][language],
        () => finish('Cancelled'),
        r.score < 40,
      ),
      decision(r),
      box([
        txt('Review details', 18, ink, FontWeight.bold),
        txt('Observed signals only. Individual model contributions are unavailable.', 13, grey),
        for (final reason in r.reasons) ...[gap(8), txt('•  $reason')],
        if (r.reasons.isEmpty)
          txt('No additional flags. Verify the recipient before paying.'),
      ]),
      if (r.hold)
        button(
          'Stop simulated sharing & recheck',
          () => setState(() {
            p.share = false;
            verified = false;
          }),
          true,
        )
      else ...[
        if (r.score >= 40)
          CheckboxListTile(
            value: verified,
            title: const Text('I verified this demo recipient independently'),
            onChanged: (v) => setState(() => verified = v ?? false),
          ),
        button(
          'Complete demo payment',
          r.score < 40 || verified
              ? () => finish(p.failed ? 'Unsettled' : 'Sent')
              : null,
          r.score >= 40,
        ),
      ],
      button('Edit payment', () => go(null), true),
    ];
  }

  Future<void> pick(String kind) async {
    try {
      final s = await const MethodChannel('shield/image')
          .invokeMethod<String>(kind);
      if (!mounted || s == null || view != View.scan) return;
      if (s.trim().isEmpty || s.length > 3000) {
        toast('Select one clear code or a shorter message.');
        return;
      }
      input.text = s;
      analyzeText();
    } catch (_) {
      toast('Image unavailable. Paste text instead.');
    }
  }

  void analyzeText() {
    stop();
    final raw = input.text.trim();
    setState(() {
      scan = raw.isEmpty ? null : engine.classify(raw);
      final url = linkPattern.firstMatch(raw);
      link = url == null ? '' : inspectLink(url[0]!);
    });
  }

  List<Widget> scanner() => [
    title('Scam scanner'),
    gap(),
    box([
      txt('English text model • Local analysis', 14, grey),
      gap(),
      TextField(
        controller: input,
        minLines: 4,
        maxLines: 7,
        maxLength: 3000,
        decoration: const InputDecoration(
          hintText:
              'Paste a message, URL or UPI request. Avoid sensitive details.',
        ),
        onChanged: (_) {
          stop();
          setState(() => scan = null);
        },
      ),
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android)
        Wrap(
          children: [
            TextButton.icon(
              onPressed: () => pick('text'),
              icon: const Icon(Icons.image_outlined),
              label: const Text('Screenshot'),
            ),
            TextButton.icon(
              onPressed: () => pick('qr'),
              icon: const Icon(Icons.qr_code),
              label: const Text('QR image'),
            ),
          ],
        ),
      button('Analyze message', analyzeText),
      TextButton(
        onPressed: () {
          input.text = scenarios.values.first().text;
          analyzeText();
        },
        child: const Text('Try a sample message'),
      ),
    ]),
    if (scan != null) ...[
      if (link.isNotEmpty) box([txt(link, 16, ink, FontWeight.bold)], ice),
      box([
        txt('MESSAGE PATTERN', 12, grey),
        title(scan == 'Unknown' ? 'Inconclusive' : scan!),
        for (final cue in {
          r'arrest|police|cbi|warrant': 'Authority or arrest language',
          r'immediately|urgent|expires|now': 'Time pressure',
          r'transfer|pay|deposit': 'Payment request',
          r'pin|otp|password': 'Credential reference',
          r'anydesk|screen|teamviewer': 'Remote access language',
        }.entries)
          if (RegExp(cue.key, caseSensitive: false).hasMatch(input.text))
            txt('•  ${cue.value}', 14, grey),
        gap(5),
        txt(
          'This small model can miss scams. It cannot confirm a sender’s identity.',
          14,
          grey,
        ),
      ]),
      voice(scan!),
      button('Review in custom checkout', () {
        p = fromMessage(input.text);
        go(View.checkout);
      }),
    ],
  ];
  List<Widget> metrics() {
    final data = engine.data;
    final m = data['metrics'], n = data['nlp'];
    final List matrix = m['matrix'];
    final timer = Stopwatch()..start();
    for (int i = 0; i < 100; i++) {
      engine.assess(p);
    }
    timer.stop();
    String pct(num v) => '${(v * 100).toStringAsFixed(2)}%';
    return [
      title('Model lab'),
      gap(),
      box([
        txt('RANDOM FOREST    /    32 TREES', 12, ice),
        gap(),
        txt(
          '${data['train']} training payments\n${data['test']} held out',
          22,
          Colors.white,
          FontWeight.bold,
        ),
        gap(),
        txt(
          'Synthetic transactions only. Forest at 0.50 before safety rules. Pilot outcomes are unknown.',
          14,
          ice,
        ),
      ], ink),
      box([
        for (final k in ['precision', 'recall', 'f1', 'fpr']) ...[
          Row(
            children: [
              Expanded(
                child: txt(k == 'fpr' ? 'False positives' : k.toUpperCase()),
              ),
              txt(pct(m[k]), 19, blue, FontWeight.bold),
            ],
          ),
          gap(9),
        ],
        const Divider(),
        txt('Actual  /  Predicted', 14, grey),
        Table(
          children: [
            for (final line in [
              ['', 'Routine', 'Fraud'],
              ['Routine', matrix[0], matrix[1]],
              ['Fraud', matrix[2], matrix[3]],
            ])
              TableRow(
                children: [
                  for (final v in line)
                    Padding(padding: const EdgeInsets.all(5), child: txt('$v')),
                ],
              ),
          ],
        ),
      ]),
      box([
        title('Feature importance'),
        txt('Across training data, independent of this payment.', 13, grey),
        for (int i = 0; i < data['names'].length; i++) ...[
          gap(),
          txt('${data['names'][i]}  •  ${pct(data['importance'][i])}'),
          gap(4),
          LinearProgressIndicator(value: data['importance'][i]),
        ],
      ]),
      box([
        title('Message classifier'),
        gap(),
        txt(
          'TF-IDF + logistic regression • 48 written examples. ${n['hits']}/${n['size']} held-out labels matched before abstention. This is a small smoke test.',
        ),
        gap(),
        txt(
          '${(timer.elapsedMicroseconds / 100000).toStringAsFixed(3)} ms / review',
          20,
          blue,
        ),
        txt(
          'Mean of 100 local reviews, including text and policy. Excludes rendering.',
          14,
          grey,
        ),
      ]),
    ];
  }

  Future<void> share(bool pdf) async {
    try {
      if (pdf) {
        await exportDraft(draft, id);
      } else {
        await Clipboard.setData(ClipboardData(text: draft));
        toast('Draft copied');
      }
    } catch (_) {
      toast('Export unavailable. Select the draft text to copy.');
    }
  }

  List<Widget> page() => switch (view) {
    View.home => home(),
    View.checkout => checkout(),
    View.review => review(),
    View.scan => scanner(),
    View.metrics => metrics(),
    View.before => [
      title('Without Shield'),
      gap(),
      box([
        txt('${p.name}  •  ${p.address}'),
        txt(money, 36, ink, FontWeight.bold),
        gap(),
        txt(
          'In this simulation the payer approves the request without a warning. No PIN is collected.',
        ),
      ]),
      button(
        'Simulate approval',
        () => finish(p.failed ? 'Unsettled' : 'Sent', demo: true),
      ),
    ],
    View.receipt || View.stopped => [
      box([
        Icon(
          outcome == 'Cancelled' ? Icons.verified_user : Icons.receipt_long,
          size: 44,
          color: ice,
        ),
        gap(),
        txt(
          outcome == 'Cancelled'
              ? 'Payment stopped'
              : outcome == 'Unsettled'
              ? 'Debited • Recipient unpaid'
              : 'Demo payment sent',
          22,
          Colors.white,
          FontWeight.bold,
        ),
        txt(money, 36, Colors.white, FontWeight.w800),
        txt(p.name, 17, ice),
        gap(),
        txt(id, 13, ice),
      ], ink),
      if (baseline)
        button('Replay with Shield', () {
          stack.removeLast();
          stack.add(View.checkout);
          go(View.review);
        }),
      button(
        outcome == 'Unsettled'
            ? 'Prepare debit dispute'
            : outcome == 'Cancelled'
            ? 'Prepare attempted scam report'
            : 'Prepare fraud report',
        () => go(View.draft),
        baseline,
      ),
      button('New payment', () => go(View.home), true),
    ],
    View.draft => [
      title('Recovery draft'),
      gap(),
      box([
        SelectableText(draft),
        if (p.text.isNotEmpty)
          toggle('Include message in export', include, (v) => include = v),
      ]),
      button('Share or save PDF', () => share(true)),
      button('Copy draft', () => share(false), true),
      box([
        txt('Reporting options', 18, ink, FontWeight.bold),
        gap(),
        txt(
          'For a real incident use verified transaction details when contacting your bank, your payment app or India’s 1930 helpline. This demo has no NPCI or government connection.',
        ),
      ]),
      button('New payment', () => go(View.home), true),
    ],
  };
  @override
  Widget build(BuildContext context) => PopScope(
    canPop: view == View.home,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) go(null);
    },
    child: Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                  child: Row(
                    children: [
                      if (view != View.home)
                        IconButton(
                          onPressed: () => go(null),
                          icon: const Icon(Icons.arrow_back),
                          tooltip: 'Back',
                        )
                      else
                        const Padding(
                          padding: EdgeInsets.all(8),
                          child: Icon(
                            Icons.verified_user_rounded,
                            color: blue,
                            size: 28,
                          ),
                        ),
                      Expanded(
                        child: txt('Paytm Shield AI', 20, ink, FontWeight.w900),
                      ),
                      if (view != View.home)
                        IconButton(
                          onPressed: () => go(View.home),
                          icon: const Icon(Icons.home_outlined),
                          tooltip: 'Home',
                        )
                      else
                        txt('UPI DEMO', 12, blue, FontWeight.bold),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    key: ValueKey(view),
                    padding: const EdgeInsets.fromLTRB(18, 4, 18, 32),
                    children: [
                      ...page(),
                      gap(),
                      Center(
                        child: txt(
                          'Simulation only  •  No PIN or real money',
                          13,
                          grey,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
