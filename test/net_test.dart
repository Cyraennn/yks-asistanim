import 'package:flutter_test/flutter_test.dart';
import 'package:yks_asistani/servisler/depo.dart';

void main() {
  test('4 yanlış 1 doğruyu götürür', () {
    expect(netHesapla(10, 4), 9);
    expect(netHesapla(8, 3), 7.25);
  });
  test('net eksiye düşebilir', () {
    expect(netHesapla(0, 2), -0.5);
  });
  test('yanlış yoksa net doğru sayısıdır', () {
    expect(netHesapla(12, 0), 12);
  });
}
