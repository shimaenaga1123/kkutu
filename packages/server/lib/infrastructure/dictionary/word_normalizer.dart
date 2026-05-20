final class WordNormalizer {
  const WordNormalizer();

  String? normalize(String line) {
    var s = _removeBom(line).trim();
    if (s.isEmpty || s.startsWith('#')) return null;

    final tabIndex = s.indexOf('\t');
    if (tabIndex >= 0) s = s.substring(0, tabIndex).trim();

    s = s.replaceAll(RegExp(r'\d+$'), '');

    s = s.replaceAll('-', '');

    s = _composeKorean(s);

    if (s.isEmpty || !RegExp(r'^[가-힣]+$').hasMatch(s)) return null;
    return s;
  }

  static String _removeBom(String s) => s.startsWith('﻿') ? s.substring(1) : s;

  static String _composeKorean(String input) {
    final buffer = StringBuffer();
    final runes = input.runes.toList();
    var i = 0;

    while (i < runes.length) {
      final code = runes[i];

      // 초성 범위: U+1100–U+1112
      if (code >= 0x1100 && code <= 0x1112) {
        if (i + 1 < runes.length) {
          final next = runes[i + 1];
          // 중성 범위: U+1161–U+1175
          if (next >= 0x1161 && next <= 0x1175) {
            final cho = code - 0x1100;
            final jung = next - 0x1161;
            var syllable = 0xAC00 + (cho * 21 + jung) * 28;

            // 종성 범위: U+11A8–U+11C2
            if (i + 2 < runes.length) {
              final jong = runes[i + 2];
              if (jong >= 0x11A8 && jong <= 0x11C2) {
                syllable += jong - 0x11A8 + 1;
                buffer.writeCharCode(syllable);
                i += 3;
                continue;
              }
            }

            buffer.writeCharCode(syllable);
            i += 2;
            continue;
          }
        }
      }

      buffer.writeCharCode(code);
      i++;
    }

    return buffer.toString();
  }
}
