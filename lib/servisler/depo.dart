import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Testte üretilen tek soru.
class Soru {
  final String soru;
  final List<String> siklar;
  final int dogru;
  final String cozum;
  final String ders;
  final String konu;
  const Soru(this.soru, this.siklar, this.dogru, this.cozum, {this.ders = '', this.konu = ''});

  Map<String, Object> toJson() =>
      {'soru': soru, 'siklar': siklar, 'dogru': dogru, 'cozum': cozum, 'ders': ders, 'konu': konu};

  /// AI'dan ya da depodan gelen JSON'u doğrular; bozuksa null.
  static Soru? fromJson(Map<String, dynamic> j, {String ders = '', String konu = ''}) {
    final s = j['soru'], c = j['siklar'], d = j['dogru'];
    if (s is! String || c is! List || c.length != 5 || d is! num) return null;
    final dogru = d.toInt();
    if (dogru < 0 || dogru > 4) return null;
    return Soru(s, c.map((e) => '$e').toList(), dogru, '${j['cozum'] ?? ''}',
        ders: (j['ders'] as String?) ?? ders, konu: (j['konu'] as String?) ?? konu);
  }
}

/// YKS neti: 4 yanlış 1 doğruyu götürür.
///
/// [dogru] ve [yanlis] sayıları verilir (boşlar nete etki etmez).
/// Dönen değer sonuç ekranında "Net: 7,25" gibi gösterilir.
double netHesapla(int dogru, int yanlis) {
  // TODO: YKS net kuralını burada uygula.
  // Düşünülecekler: net eksiye düşebilir mi (ÖSYM'de düşebilir)? Kaç basamağa yuvarlanmalı?
  return dogru.toDouble();
}

class Depo {
  static late SharedPreferences _p;
  static Future<void> baslat() async => _p = await SharedPreferences.getInstance();

  // ---- Yanlış yapılan sorular ----
  static List<Soru> yanlislar() {
    final ham = _p.getStringList('yanlislar') ?? const [];
    return [
      for (final s in ham) ?Soru.fromJson(jsonDecode(s) as Map<String, dynamic>),
    ];
  }

  /// Yeni yanlışları başa ekler, doğru çözülenleri listeden çıkarır.
  static Future<void> yanlislariGuncelle(List<Soru> yanlis, List<Soru> dogru) async {
    final cikar = {for (final s in [...yanlis, ...dogru]) s.soru};
    final liste = [...yanlis, ...yanlislar().where((s) => !cikar.contains(s.soru))].take(200);
    await _p.setStringList('yanlislar', [for (final s in liste) jsonEncode(s.toJson())]);
  }

  static Future<void> yanlisSil(Soru soru) => yanlislariGuncelle(const [], [soru]);

  // ---- İstatistik ----
  static int get cozulen => _p.getInt('cozulen') ?? 0;
  static int get dogruSayisi => _p.getInt('dogru') ?? 0;

  static Future<void> testKaydet(int dogru, int toplam) async {
    await _p.setInt('cozulen', cozulen + toplam);
    await _p.setInt('dogru', dogruSayisi + dogru);
  }

  // ---- Basit ayarlar ----
  static String metin(String anahtar, String varsayilan) => _p.getString(anahtar) ?? varsayilan;
  static Future<void> metinKaydet(String anahtar, String deger) => _p.setString(anahtar, deger);
}
