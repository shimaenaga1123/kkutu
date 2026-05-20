import 'duim_table.dart';

const int _syllableBase = 0xAC00; // '가'
const int _vowelCount = 21;
const int _finalCount = 28;

Set<String> duimEquivalents(String syllable, {required bool allowDuim}) {
  if (!allowDuim) return {syllable};

  final code = syllable.runes.first;
  if (!_isKoreanSyllable(code)) return {syllable};

  final (initial, vowel, fin) = _decompose(code);
  final result = <String>{syllable};

  final rule = duimConsonantRules[initial];
  if (rule != null) {
    final newInitial = iGlideVowels.contains(vowel) ? rule.iGlide : rule.other;
    if (newInitial != null) {
      result.add(_compose(newInitial, vowel, fin));
    }
  }

  return result;
}

bool _isKoreanSyllable(int code) =>
    code >= 0xAC00 && code <= 0xD7A3; // '가' ~ '힣'

(int, int, int) _decompose(int code) {
  final offset = code - _syllableBase;
  final fin = offset % _finalCount;
  final vowel = (offset ~/ _finalCount) % _vowelCount;
  final initial = offset ~/ (_finalCount * _vowelCount);
  return (initial, vowel, fin);
}

String _compose(int initial, int vowel, int fin) => String.fromCharCode(
  _syllableBase + (initial * _vowelCount + vowel) * _finalCount + fin,
);
