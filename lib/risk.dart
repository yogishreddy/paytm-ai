import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';

class Payment {
  Payment(
    this.name,
    this.amount,
    this.text, {
    this.fresh = true,
    this.call = false,
    this.share = false,
    this.link = false,
    this.usual = 1000,
    this.rapid = false,
    this.device = false,
    this.failed = false,
    this.consent = false,
  });
  String name, text;
  int amount, usual;
  bool fresh, call, share, link, rapid, device, failed, consent;
  String get address =>
      '${name.toLowerCase().replaceAll(RegExp('[^a-z0-9]'), '')}@demo';
  List<num> get inputs => [
    log(1 + amount),
    log(1 + amount / usual),
    fresh ? 1 : 0,
    for (final f in [call, share, link]) consent ? (f ? 1 : 0) : -1,
    rapid ? 1 : 0,
    device ? 1 : 0,
  ];
}

final scenarios = <String, Payment Function()>{
  'Digital arrest': () => Payment(
    'Cyber Officer',
    48000,
    'Cyber police officer: you are under digital arrest. Transfer money now for verification.',
    call: true,
    share: true,
    usual: 4000,
  ),
  'Courier': () => Payment(
    'Parcel Desk',
    15000,
    'Your parcel is blocked. Pay customs charges now.',
    call: true,
    link: true,
  ),
  'Fake buyer': () => Payment(
    'Online Buyer',
    8500,
    'Scan QR to receive money from the buyer. Enter UPI PIN.',
    link: true,
  ),
  'Cashback': () => Payment(
    'Rewards Desk',
    2999,
    'Claim your cashback reward now. Click link.',
    link: true,
  ),
  'Remote access': () => Payment(
    'Help Desk',
    25000,
    'Install AnyDesk and share screen for refund.',
    share: true,
    call: true,
  ),
  'Routine purchase': () =>
      Payment('Neha Stores', 450, 'Milk and groceries', fresh: false),
  'Failed debit': () =>
      Payment('Neha Stores', 800, 'Groceries', fresh: false, failed: true),
  'Custom payment': () => Payment('Aman Sharma', 12500, ''),
};

class Review {
  const Review(this.score, this.label, this.reasons, this.hold,
      this.model, this.floors, this.message);
  final int model;
  final Map<String, int> floors;
  final ({String tag, double? confidence}) message;
  final int score;
  final String label;
  final List<String> reasons;
  final bool hold;
  String get level => score >= 90
      ? 'Critical'
      : score >= 70
      ? 'High'
      : score >= 40
      ? 'Verify'
      : 'Low';
}

class Engine {
  Engine(this.data);
  final Map<String, dynamic> data;
  static Future<Engine> load() async =>
      Engine(jsonDecode(await rootBundle.loadString('assets/model.json')));
  double predict(List<num> row) {
    double sum = 0;
    final List trees = data['trees'];
    for (final tree in trees) {
      List node = tree[0];
      while (node[0] != -2) {
        node = tree[row[node[0]] <= node[1] ? node[2] : node[3]];
      }
      sum += node[4];
    }
    return sum / trees.length;
  }

  String classify(String message) => analyze(message).tag;

  ({String tag, double? confidence}) analyze(String message) {
    final m = data['nlp'];
    final words = RegExp('[a-z0-9]+')
        .allMatches(message.toLowerCase())
        .map((e) => e[0]!)
        .toList();
    final counts = <String, int>{};
    for (var i = 0; i < words.length; i++) {
      for (final term in [words[i], if (i > 0) '${words[i - 1]} ${words[i]}']) {
        counts[term] = (counts[term] ?? 0) + 1;
      }
    }
    final v = <int, double>{};
    double norm = 0;
    for (int i = 0; i < m['terms'].length; i++) {
      final n = counts[m['terms'][i]];
      if (n == null) continue;
      final double value = m['idf'][i] * n;
      norm += value * value;
      v[i] = value;
    }
    if (norm == 0) return (tag: 'Unknown', confidence: null);
    final scores = <double>[];
    for (int j = 0; j < m['classes'].length; j++) {
      double s = m['bias'][j];
      for (final e in v.entries) {
        s += e.value * m['weights'][j][e.key] / sqrt(norm);
      }
      scores.add(s);
    }
    final best = scores.reduce(max);
    final confidence = 1.0 / scores.map((x) => exp(x - best)).reduce((a, b) => a + b);
    final String tag = confidence < 0.4 ? 'Unknown' : m['classes'][scores.indexOf(best)];
    return (tag: tag, confidence: confidence);
  }

  Review assess(Payment p, {bool removeCall = false, bool removeSharing = false}) {
    final message = analyze(p.text);
    final tag = message.tag;
    final call = p.consent && p.call && !removeCall;
    final inputs = p.inputs;
    if (p.consent && removeCall) inputs[3] = 0;
    if (p.consent && removeSharing) inputs[4] = 0;
    final suspect = tag != 'Routine' && tag != 'Unknown';
    final sharing = p.consent && p.share && !removeSharing;
    final flagged = p.consent && p.link;
    final ratio = p.amount / p.usual;
    final large = p.fresh && p.amount >= 2000;
    final request = linkPattern.hasMatch(p.text);
    final model = (100 * predict(inputs)).round();
    final floors = <String, int>{
      if (sharing) 'Screen sharing': 95,
      if (flagged) 'Flagged link': 70,
      if (request) 'Unverified link': 40,
      if (suspect) 'Message pattern': 75,
      if (large && ratio >= 8) 'Unusually large first payment': 45,
      if (large && call) 'Unknown call during first transfer ≥ ₹2,000': 70,
    };
    final score = floors.values.fold<int>(model, max);
    return Review(
      score,
      suspect
          ? tag
          : sharing
          ? 'Remote access'
          : flagged
          ? 'Suspicious link'
          : score >= 40
          ? 'Unusual transfer'
          : tag == 'Unknown' && p.text.trim().isNotEmpty
          ? 'Inconclusive message'
          : 'Routine',
      [
        if (sharing) 'Screen sharing active',
        if (call) 'Unknown caller on the line',
        if (flagged) 'Flagged payment link',
        if (request) 'Unverified link in message',
        if (suspect) 'Message resembles ${tag.toLowerCase()} examples',
        if (p.fresh) 'First payment to ${p.name}',
        if (ratio >= 2) '${ratio.toStringAsFixed(1)}× your usual amount',
        if (p.rapid) 'Rapid payments',
        if (p.device) 'New device',
        if (!p.consent) 'Device signals unavailable',
      ],
      sharing,
      model,
      floors,
      message,
    );
  }
}

final linkPattern = RegExp(r'(?:https?|upi)://\S+', caseSensitive: false);

Payment fromMessage(String text) {
  final url = linkPattern.firstMatch(text)?[0];
  if (url != null) {
    final uri = Uri.tryParse(url);
    if (uri?.scheme == 'upi' && uri?.host == 'pay') {
      try {
        final q = uri!.queryParametersAll;
        if (q.values.every((values) => values.length == 1) &&
            (q['pa']?.single.contains('@') ?? false) &&
            (q['cu']?.single ?? 'INR') == 'INR') {
          final amount = q['am']?.single ?? '';
          final name = q['pn']?.single.trim() ?? '';
          return Payment(
            name.isEmpty || name.length > 50 ? 'Unverified recipient' : name,
            RegExp(r'^[0-9]{1,7}(\.0{1,2})?$').hasMatch(amount)
                ? int.parse(amount.split('.').first)
                : 0,
            text,
          );
        }
      } on FormatException {
        /* leave fields for manual review */
      }
    }
  }
  return Payment('Unverified recipient', 0, text);
}

String inspectLink(String raw) {
  try {
    return _describeLink(raw);
  } on FormatException {
    return 'Unreadable link';
  }
}

String _describeLink(String raw) {
  final uri = Uri.tryParse(raw.trim());
  if (uri == null) return 'Unreadable link';
  if (uri.scheme == 'upi' && uri.host == 'pay') {
    final q = uri.queryParametersAll;
    if (q.values.any((v) => v.length != 1) ||
        !(q['pa']?.single.contains('@') ?? false)) {
      return 'Ambiguous or missing payment address. Do not proceed.';
    }
    final p = uri.queryParameters;
    return 'Outgoing UPI request\nTo ${p['pa']}\nClaimed name • ${p['pn'] ?? 'unspecified'}\nAmount • ${p['am'] ?? 'unspecified'} ${p['cu'] ?? 'INR'}\nNote • ${p['tn'] ?? 'none'}\nRecipient identity unverified.';
  }
  return uri.hasAuthority
      ? 'External destination • ${uri.host}\nReputation unknown. Link was not opened.'
      : '';
}
