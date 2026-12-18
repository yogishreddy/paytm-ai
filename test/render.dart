import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paytm_shield/main.dart';
import 'package:paytm_shield/risk.dart';

void main() {
  testWidgets('Capture demo screens', (t) async {
    final dir = Platform.environment['FLUTTER_ROOT']!;
    await t.runAsync(() async {
      final fonts = FontLoader('Roboto');
      for (final f in ['regular', 'medium', 'bold', 'black']) {
        fonts.addFont(
          File('$dir/bin/cache/artifacts/material_fonts/roboto-$f.ttf')
              .readAsBytes()
              .then(ByteData.sublistView),
        );
      }
      await fonts.load();
      for (final s in ['Hindi', 'Telugu']) {
        await (FontLoader(s)..addFont(
              rootBundle.load(
                s == 'Hindi' ? 'assets/Devanagari.ttf' : 'assets/Telugu.ttf',
              ),
            ))
            .load();
      }
      await (FontLoader(
        'MaterialIcons',
      )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
    });
    final engine = (await t.runAsync(Engine.load))!;
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(390, 844);
    final key = GlobalKey();
    await t.pumpWidget(RepaintBoundary(key: key, child: Shield(engine)));
    Future<void> capture(String name) async {
      await t.pumpAndSettle();
      final boundary =
          key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      await t.runAsync(() async {
        final im = await boundary.toImage(pixelRatio: 1);
        File('docs/screens/$name.png').writeAsBytesSync(
          (await im.toByteData(format: ui.ImageByteFormat.png))!.buffer
              .asUint8List(),
        );
        im.dispose();
      });
    }

    Future<void> press(String name) async {
      await t.tap(find.text(name));
      await t.pumpAndSettle();
    }

    await capture('home');
    await press('Try the digital arrest demo');
    await capture('checkout');
    await press('Use demo device signals');
    await capture('signals');
    await press('Simulate without Shield');
    await press('Simulate approval');
    await capture('receipt');
    await press('Replay with Shield');
    await capture('warning');
    await press('Cancel payment');
    await capture('stopped');
    await press('Prepare attempted scam report');
    await capture('draft');
    await t.tap(find.byTooltip('Home'));
    await t.pumpAndSettle();
    await press('Model lab');
    await capture('metrics');
    await t.tap(find.byTooltip('Home'));
    await t.pumpAndSettle();
    await t.scrollUntilVisible(
      find.text('Failed debit'),
      180,
      scrollable: find.byType(Scrollable).first,
    );
    await t.pumpAndSettle();
    await press('Failed debit');
    await press('Review with Shield');
    await press('Complete demo payment');
    await capture('failed');
    await press('Prepare debit dispute');
    await capture('debit');
  });
}
