import 'dart:math' as math;

import 'document.dart';

/// Search-only normalization. Persisted text, native word order and geometry
/// are never changed by this projection.
String normalizeReaderText(String value) {
  final output = StringBuffer();
  for (final rune in value.toLowerCase().runes) {
    if (rune == 0x640 ||
        rune == 0x200c ||
        rune == 0x200d ||
        rune == 0x200e ||
        rune == 0x200f ||
        (rune >= 0x64b && rune <= 0x65f) ||
        rune == 0x670) {
      continue;
    }
    output.writeCharCode(switch (rune) {
      0x64a || 0x649 => 0x6cc,
      0x643 => 0x6a9,
      >= 0x660 && <= 0x669 => rune - 0x660 + 0x30,
      >= 0x6f0 && <= 0x6f9 => rune - 0x6f0 + 0x30,
      _ => rune,
    });
  }
  return output.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
}

/// Map substring matches to the original immutable word indices. A match
/// within a word is emitted once, not once for every preceding word.
List<ReaderHit> matchReaderPage(
  List<PageWord> words,
  String needle,
  int page, {
  required int limit,
}) {
  if (needle.isEmpty || limit <= 0) return const [];
  final buffer = StringBuffer();
  final spans = <(int, int, int)>[];
  for (var index = 0; index < words.length; index++) {
    final text = normalizeReaderText(words[index].text);
    if (text.isEmpty) continue;
    if (buffer.isNotEmpty) buffer.write(' ');
    final start = buffer.length;
    buffer.write(text);
    spans.add((start, buffer.length, index));
  }
  final haystack = buffer.toString();
  final hits = <ReaderHit>[];
  var offset = 0;
  var firstSpan = 0;
  var lastSpan = 0;
  (int, int)? previous;
  while (offset < haystack.length && hits.length < limit) {
    final found = haystack.indexOf(needle, offset);
    if (found < 0) break;
    final end = found + needle.length;
    offset = found + 1;
    while (firstSpan < spans.length && spans[firstSpan].$2 <= found) {
      firstSpan++;
    }
    if (firstSpan == spans.length) break;
    lastSpan = math.max(firstSpan, lastSpan);
    while (lastSpan + 1 < spans.length && spans[lastSpan].$2 < end) {
      lastSpan++;
    }
    final first = spans[firstSpan].$3;
    final last = spans[lastSpan].$3;
    final range = (first, last);
    if (last - first >= 12 || range == previous) continue;
    previous = range;
    hits.add(
      ReaderHit(
        page,
        first,
        last,
        words.sublist(first, last + 1).map((word) => word.text).join(' '),
      ),
    );
  }
  return hits;
}

/// Exact hit on tap; bounded same-line gap tolerance while extending a
/// selection. Do not select a distant column or snap across line spacing.
int? readerWordAt(
  List<PageWord> words,
  double x,
  double y, {
  required double pageWidth,
  bool extend = false,
}) {
  if (!x.isFinite ||
      !y.isFinite ||
      !pageWidth.isFinite ||
      pageWidth <= 0 ||
      x < 0 ||
      x > 1 ||
      y < 0 ||
      y > 1) {
    return null;
  }
  int? nearest;
  var distance = math.min(12 / pageWidth, 0.02);
  for (var i = 0; i < words.length; i++) {
    final box = words[i].box;
    if (box.contains(x, y)) return i;
    if (!extend || y < box.top || y > box.bottom) continue;
    final gap = x < box.left ? box.left - x : x - box.right;
    if (gap < distance) {
      distance = gap;
      nearest = i;
    }
  }
  return nearest;
}
