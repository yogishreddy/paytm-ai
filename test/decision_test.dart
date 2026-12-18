import 'dart:ui' as ui;

import 'package:flutter/services.dart' show MethodChannel;
import 'package:flutter_test/flutter_test.dart';
import 'package:paytm_shield/advice.dart';
import 'package:paytm_shield/main.dart' show Shield;
import 'package:paytm_shield/risk.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Engine engine;
  setUpAll(() async {
    engine = await Engine.load();
  });

  test('new phrases, no vocabulary and missing observations', () {
    expect(engine.classify('milk groceries shop today'), 'Routine');
    final scam = engine.analyze('police officer digital arrest warrant now');
    expect(scam.tag, 'Digital arrest');
    expect(scam.confidence, greaterThanOrEqualTo(.4));
    final p = Payment('Shop', 100, 'తెలుగు', fresh: false, share: true);
    expect(p.inputs.sublist(3, 6), [-1, -1, -1]);
    final r = engine.assess(p);
    expect(r.message.confidence, isNull);
    expect(r.label, isNot('Routine'));
    expect(r.hold, isFalse);
  });

  test('preview recomputes model and rules without clearing hold', () {
    final p = scenarios['Digital arrest']!()..consent = true;
    final r = engine.assess(p);
    expect(r.hold, isTrue);
    expect(r.floors['Screen sharing'], 95);
    expect(r.score, greaterThanOrEqualTo(95));
    final preview = engine.assess(p, removeSharing: true, removeCall: true);
    expect(preview.hold, isFalse);
    expect(preview.floors.values, isNot(contains(70)));
    expect(engine.assess(p).hold, isTrue);
    p.share = false;
    p.call = false;
    expect(preview.model, engine.assess(p).model);
    expect(preview.score, engine.assess(p).score);
  });

  test('ambiguous or malformed requests never prefill amount', () {
    for (final query in ['pa=a@demo&pa=b@demo', 'pa=missing', 'pa=a@demo&am=2']) {
      expect(fromMessage('upi://pay?$query&am=300').amount, 0);
    }
  });

  test('localized warning includes sharing advice and fallback', () {
    for (final i in [1, 2]) {
      expect(warning('Digital arrest', i, true),
          '${advice["Digital arrest"]![i]} ${advice["Remote access"]![i]}');
      expect(warning('Unknown', i, false), isNotEmpty);
      expect(warning('Unrecognized', i, false), advice['Unknown']![i]);
    }
  });

  testWidgets('unsupported voice leaves Telugu advice visible', (tester) async {
    const channel = MethodChannel('flutter_tts');
    final messenger = tester.binding.defaultBinaryMessenger;
    String? requested;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'setLanguage') {
        requested = call.arguments as String;
        return 0;
      }
      return 1;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    tester.view.physicalSize = const ui.Size(600, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(Shield(engine));
    for (final label in ['Try the digital arrest demo', 'Use demo device signals',
      'Review with Shield', 'తెలుగు', 'వినండి']) {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }
    await tester.pump(const Duration(milliseconds: 100));
    expect(requested, 'te-IN');
    expect(find.textContaining('ఆడియో అందుబాటులో లేదు'), findsOneWidget);
    expect(find.text(warning('Digital arrest', 2, true)), findsOneWidget);
    await tester.tap(find.text('How AI made this decision'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Without both'), findsOneWidget);
    expect(find.text('Complete demo payment'), findsNothing);
  });
}
