import "dart:async";
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:paytm_shield/main.dart' as app;
import 'package:paytm_shield/risk.dart';

Future<void> main() async {
  Timer.periodic(const Duration(milliseconds: 10), (_) {
    WidgetsBinding.instance.scheduleFrame();
  });
  stderr.writeln("start");
  WidgetsFlutterBinding.ensureInitialized();
  FlutterError.onError = (e) {
    stderr.writeln(e);
    exit(1);
  };
  for (final f in ['Bold', 'Medium', 'Regular']) {
    final loader = FontLoader('Roboto')
      ..addFont(
        File(
          '${Platform.environment['HOME']}/flutter/bin/cache/artifacts/material_fonts/Roboto-$f.ttf',
        ).readAsBytes().then(ByteData.sublistView),
      );
    await loader.load();
    stderr.writeln(f);
  }
  final icons = FontLoader('MaterialIcons')
    ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
  await icons.load();
  final key = GlobalKey();
  runApp(
    OverflowBox(
      minWidth: 390,
      maxWidth: 390,
      minHeight: 844,
      maxHeight: 844,
      alignment: Alignment.topLeft,
      child: SizedBox(
        width: 390,
        height: 844,
        child: RepaintBoundary(
          key: key,
          child: MediaQuery(
            data: const MediaQueryData(size: Size(390, 844)),
            child: app.Shield(await Engine.load()),
          ),
        ),
      ),
    ),
  );
  Future<void> wait() => Future.delayed(const Duration(milliseconds: 500));
  Future<void> shot(String name) async {
    await wait();
    final r = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final im = await r.toImage(pixelRatio: 2);
    File('docs/screens/$name.png').writeAsBytesSync(
      (await im.toByteData(format: ui.ImageByteFormat.png))!.buffer
          .asUint8List(),
    );
  }

  Future<void> press(String label) async {
    Widget? found;
    void visit(Element e) {
      final w = e.widget;
      if (w is FilledButton && (w.child as Text).data!.startsWith(label)) {
        found = w;
      }
      if (w is Switch &&
          (label == 'failed' || label == 'allow' && found == null)) {
        found = w;
      }
      e.visitChildren(visit);
    }

    key.currentContext!.visitChildElements(visit);
    if (found is Switch) {
      (found as Switch).onChanged!(!(found as Switch).value);
    } else {
      (found as FilledButton).onPressed!();
    }
    await wait();
  }

  await press('Try');
  await shot('checkout');
  await press('allow');
  await shot('signals');
  await press('Review');
  await shot('warning');
  await press('Cancel');
  await shot('stopped');
  await press('Prepare');
  await shot('draft');
  exit(0);
}
