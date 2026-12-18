import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

// Render through Flutter's font fallback so local scripts survive export.
Future<Uint8List> buildReport(String draft) async {
  final doc = pw.Document();
  final painter = TextPainter(
    text: TextSpan(
      text: draft,
      style: const TextStyle(
        color: Color(0xff102951),
        fontSize: 21,
        fontFamilyFallback: ['Hindi', 'Telugu'],
        height: 1.55,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout(maxWidth: 880);
  final lines = painter.computeLineMetrics();
  var top = 0.0;
  for (int i = 0; i < lines.length; i += 32) {
    final end = lines[(i + 31).clamp(0, lines.length - 1)];
    final bottom = end.baseline + end.descent;
    final rec = ui.PictureRecorder();
    final canvas = Canvas(rec)..scale(2);
    canvas.clipRect(Rect.fromLTWH(0, 0, 880, bottom - top));
    painter.paint(canvas, Offset(0, -top));
    final picture = rec.endRecording();
    final image = await picture.toImage(1760, ((bottom - top) * 2).ceil());
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final png = pw.MemoryImage(bytes!.buffer.asUint8List());
    doc.addPage(
      pw.Page(
        build: (_) => pw.Align(
          alignment: pw.Alignment.topLeft,
          child: pw.Image(png, width: 490),
        ),
      ),
    );
    image.dispose();
    picture.dispose();
    top = bottom;
  }
  painter.dispose();
  return doc.save();
}

Future<void> exportDraft(String draft, String id) async {
  await Printing.sharePdf(bytes: await buildReport(draft), filename: '$id.pdf');
}
