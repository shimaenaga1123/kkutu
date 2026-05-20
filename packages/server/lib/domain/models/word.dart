import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:characters/characters.dart';

import '../rules/duim/duim_mapper.dart';

part 'word.freezed.dart';

@freezed
abstract class Word with _$Word {
  const Word._();

  const factory Word({
    required String text,
    required String normalized,
    required Set<String> firstCharCandidates,
  }) = _Word;

  factory Word.fromInput(String raw, {bool allowDuim = true}) {
    final normalized = raw.trim().replaceAll(RegExp(r'\s+'), '');
    final candidates = duimEquivalents(normalized, allowDuim: allowDuim);
    return Word(
      text: raw,
      normalized: normalized,
      firstCharCandidates: candidates,
    );
  }

  String get lastChar => normalized.characters.last;
  bool get isValid => normalized.length >= 2;
}
