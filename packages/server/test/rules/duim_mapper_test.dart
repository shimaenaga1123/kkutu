import 'package:server/domain/rules/duim/duim_mapper.dart';
import 'package:test/test.dart';

void main() {
  group('duimEquivalents — table-driven', () {
    const cases = [
      (syllable: '가', allow: true, want: {'가'}),
      (syllable: '라', allow: true, want: {'라', '나'}),
      (syllable: '락', allow: true, want: {'락', '낙'}),
      (syllable: '리', allow: true, want: {'리', '이'}),
      (syllable: '려', allow: true, want: {'려', '여'}),
      (syllable: '류', allow: true, want: {'류', '유'}),
      (syllable: '료', allow: true, want: {'료', '요'}),
      (syllable: '랴', allow: true, want: {'랴', '야'}),
      (syllable: '력', allow: true, want: {'력', '역'}),
      (syllable: '나', allow: true, want: {'나'}),
      (syllable: '니', allow: true, want: {'니', '이'}),
      (syllable: '녀', allow: true, want: {'녀', '여'}),
      (syllable: '뉴', allow: true, want: {'뉴', '유'}),
      (syllable: '라', allow: false, want: {'라'}),
      (syllable: '리', allow: false, want: {'리'}),
      (syllable: 'A', allow: true, want: {'A'}),
    ];

    for (final c in cases) {
      test('"${c.syllable}" allowDuim=${c.allow} → ${c.want}', () {
        expect(duimEquivalents(c.syllable, allowDuim: c.allow), equals(c.want));
      });
    }
  });
}
