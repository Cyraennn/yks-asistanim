import 'package:flutter_test/flutter_test.dart';
import 'package:yks_asistani/servisler/ai.dart';
import 'package:yks_asistani/servisler/depo.dart';

void main() {
  test('düzgün JSON olduğu gibi çözülür', () {
    final j = AiServisi.jsonAyikla(r'Al bakalım: {"soru":"\\( x^2 \\) nedir?\nDüşün."} bitti');
    expect(j?['soru'], '${r'\( x^2 \) nedir?'}\nDüşün.');
  });

  test('tek ters bölülü LaTeX onarılır', () {
    final j = AiServisi.jsonAyikla(r'{"soru":"\( \frac{1}{2} \times 4 \) kaçtır?","cozum":"\[ 2 \]"}');
    expect(j?['soru'], r'\( \frac{1}{2} \times 4 \) kaçtır?');
    expect(j?['cozum'], r'\[ 2 \]');
  });

  test('bozuk soru elenir', () {
    expect(Soru.fromJson({'soru': 'a', 'siklar': ['1', '2'], 'dogru': 0}), isNull);
    expect(Soru.fromJson({'soru': 'a', 'siklar': ['1', '2', '3', '4', '5'], 'dogru': 7}), isNull);
    expect(Soru.fromJson({'soru': 'a', 'siklar': ['1', '2', '3', '4', '5'], 'dogru': 2})?.dogru, 2);
  });
}
