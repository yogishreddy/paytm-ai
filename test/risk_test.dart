import 'package:paytm_shield/report.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paytm_shield/risk.dart';
import 'package:paytm_shield/main.dart';
import 'package:flutter/material.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Engine engine;
  setUpAll(() async {
    engine = await Engine.load();
  });
  test('Dart forest reproduces sklearn predictions', () {
    for (final pair in engine.data['checks']) {
      expect(engine.predict(List<num>.from(pair[0])), closeTo(pair[1], 1e-6));
    }
  });
  test('Consent and sharing priority across all flag combinations', () {
    for (int i = 0; i < 32; i++) {
      final p = Payment(
        'Test',
        i.isOdd ? 2000 : 2001,
        '',
        fresh: i & 2 != 0,
        call: i & 4 != 0,
        share: i & 8 != 0,
        link: i & 16 != 0,
      );
      expect(p.inputs.sublist(3, 6), [-1, -1, -1]);
      expect(engine.assess(p).hold, isFalse);
      p.consent = true;
      final r = engine.assess(p);
      expect(r.hold, p.share);
      if (p.share) expect(r.score, greaterThanOrEqualTo(95));
    }
  });
  test('Pitch scenarios and unknown messages', () {
    for (final s in scenarios.keys.take(5)) {
      final p = scenarios[s]!()..consent = true;
      expect(engine.assess(p).label, s);
      expect(engine.assess(p).score, greaterThanOrEqualTo(70));
    }
    expect(engine.assess(scenarios['Routine purchase']!()).score, lessThan(40));
    expect(engine.classify('xyzzy'), 'Unknown');
    expect(engine.classify('your kyc expired update kyc now'), 'KYC');
    expect(engine.classify('guaranteed investment returns'), 'Investment');
  });
  test('UPI parser reports destination and rejects ambiguous addresses', () {
    expect(inspectLink('upi://pay?pa=a%40demo&am=300'), contains('a@demo'));
    expect(inspectLink('upi://pay?pa=a@demo&pa=b@demo'), contains('Ambiguous'));
  });
  test('Message handoff never invents a payment amount', () {
    expect(fromMessage('hello').amount, 0);
    expect(fromMessage('upi://pay?pa=shop@demo&am=12.50').amount, 0);
    expect(fromMessage('upi://pay?pa=shop@demo&am=120.00').amount, 120);
    expect(
      engine.assess(fromMessage('upi://pay?pa=shop@demo&am=120')).score,
      greaterThanOrEqualTo(40),
    );
  });
  test('Generate multipage PDF locally', () async {
    final bytes = await buildReport('DEMO REPORT\n' * 42);
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    expect(bytes.length, greaterThan(1000));
  });
  Future<void> tap(WidgetTester t, String label) async {
    t.state<ScrollableState>(find.byType(Scrollable).first).position.jumpTo(0);
    await t.pumpAndSettle();
    final f = find.text(label);
    await t.scrollUntilVisible(
      f,
      180,
      scrollable: find.byType(Scrollable).first,
    );
    await t.ensureVisible(f);
    await t.pumpAndSettle();
    await t.tap(f);
    await t.pumpAndSettle();
  }

  testWidgets('Compare both endings and prepare an attempted scam draft', (
    t,
  ) async {
    await t.pumpWidget(Shield(engine));
    for (final label in [
      'Try the digital arrest demo',
      'Use demo device signals',
      'Simulate without Shield',
      'Simulate approval',
      'Replay with Shield',
    ]) {
      await tap(t, label);
    }
    expect(find.text('Digital arrest'), findsOneWidget);
    expect(find.text('Complete demo payment'), findsNothing);
    await tap(t, 'తెలుగు');
    await tap(t, 'చెల్లింపు రద్దు చేయండి');
    expect(find.text('Payment stopped'), findsOneWidget);
    await tap(t, 'Prepare attempted scam report');
    expect(find.text('Recovery draft'), findsOneWidget);
  });
  testWidgets('Failed debit and recovery', (t) async {
    await t.pumpWidget(Shield(engine));
    for (final label in [
      'Failed debit',
      'Review with Shield',
      'Complete demo payment',
      'Prepare debit dispute',
    ]) {
      await tap(t, label);
    }
    expect(find.text('Recovery draft'), findsOneWidget);
  });
  testWidgets('Scanner analyzes custom input', (t) async {
    await t.pumpWidget(Shield(engine));
    await tap(t, 'Scam scanner');
    await t.enterText(find.byType(TextField), 'claim cashback reward');
    await tap(t, 'Analyze message');
    expect(find.text('Cashback'), findsOneWidget);
  });
}
