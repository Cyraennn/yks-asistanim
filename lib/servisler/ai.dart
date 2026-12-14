import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:image/image.dart' as img;

import 'anahtar.dart';

/// Kullanıcıya gösterilecek Türkçe hata.
class AiHatasi implements Exception {
  final String mesaj;
  const AiHatasi(this.mesaj);
  @override
  String toString() => mesaj;
}

class _Yogun implements Exception {
  final AiHatasi hata;
  const _Yogun(this.hata);
}

/// Sohbetteki tek mesaj. [resimler] base64 JPEG (yalnız kullanıcı mesajında).
/// [kalici] resimler her istekte yeniden gönderilir (ör. PDF sayfaları).
class Mesaj {
  final String rol; // 'user' | 'assistant'
  final String metin;
  final List<String> resimler;
  final bool kalici;
  const Mesaj(this.rol, this.metin, {this.resimler = const [], this.kalici = false});

  Mesaj get resimsiz => Mesaj(rol, metin);

  Map<String, Object> toJson() => {
        'role': rol,
        'content': resimler.isEmpty
            ? metin
            : [
                for (final r in resimler)
                  {
                    'type': 'image_url',
                    'image_url': {'url': 'data:image/jpeg;base64,$r'},
                  },
                {'type': 'text', 'text': metin.isEmpty ? 'Bunu çöz.' : metin},
              ],
      };
}

/// Hangi modellerin, kaç kez ve ne kadar beklenerek deneneceği.
/// Her grup tek istekte gider (OpenRouter grup içinde sıradakine kendisi geçer).
class AiAyar {
  final List<List<String>> gruplar;
  final int tur;
  final Duration sure;
  final int azamiToken;
  final bool azDusun;
  const AiAyar(this.gruplar, {this.tur = 2, this.sure = const Duration(seconds: 90), this.azamiToken = 6000, this.azDusun = false});

  /// Sohbet ve anlatım: hepsi resim okuyabiliyor.
  static const sohbet = AiAyar([
    ['nvidia/nemotron-3.5-super-vl:free', 'google/gemma-4-31b-it:free', 'google/gemma-4-26b-a4b-it:free'],
    ['dots-studio/dots-3-note-preview:free', 'thinkingmachines/inkling-small:free'],
  ]);

  /// Test sorusu (JSON): nemotron-3.5 burada düşünmeye takılıp boş dönüyordu.
  /// nemotron-3-ultra az düşünerek düzgün JSON veriyor ama yavaş.
  static const soru = AiAyar([
    ['nvidia/nemotron-3-ultra-550b-a55b:free', 'google/gemma-4-31b-it:free', 'google/gemma-4-26b-a4b-it:free'],
  ], tur: 1, sure: Duration(seconds: 200), azamiToken: 8000, azDusun: true);

  /// PDF'ten soru (resimli olabilir): resim okuyabilen modeller.
  static const soruResimli = AiAyar([
    ['google/gemma-4-31b-it:free', 'google/gemma-4-26b-a4b-it:free', 'nvidia/nemotron-3.5-super-vl:free'],
  ], tur: 1, sure: Duration(seconds: 200), azamiToken: 8000, azDusun: true);
}

class AiServisi {
  // Gömülü anahtar yok: her kullanıcı kendi OpenRouter hesabıyla giriş yapar (bkz. Anahtar).
  static final _adres = Uri.parse('https://openrouter.ai/api/v1/chat/completions');

  /// [sistem] talimatıyla birlikte sohbet geçmişini gönderir, cevap metnini döndürür.
  /// Kullanıcının ücretsiz hesabında günde ~50 istek hakkı var; her deneme bundan düşer, o yüzden
  /// deneme sayısı [ayar] ile sınırlı tutulur.
  Future<String> sor(String sistem, List<Mesaj> gecmis, {AiAyar ayar = AiAyar.sohbet}) async {
    if ((Anahtar.deger ?? '').isEmpty) {
      await Anahtar.sil(); // giriş ekranına döner
      throw const AiHatasi('Önce OpenRouter hesabınla giriş yapmalısın.');
    }
    final mesajlar = [
      {'role': 'system', 'content': sistem},
      // Eski resimleri tekrar göndermemek için sadece son mesajın ve kalıcı mesajların resmi kalır.
      for (var i = 0; i < gecmis.length; i++)
        (i == gecmis.length - 1 || gecmis[i].kalici ? gecmis[i] : gecmis[i].resimsiz).toJson(),
    ];

    AiHatasi sonHata = const AiHatasi('Beklenmeyen hata.');
    for (var tur = 0; tur < ayar.tur; tur++) {
      if (tur > 0) await Future.delayed(const Duration(seconds: 3));
      for (final grup in ayar.gruplar) {
        try {
          return await _istek(grup, mesajlar, ayar);
        } on _Yogun catch (e) {
          sonHata = e.hata;
        }
      }
    }
    throw sonHata;
  }

  Future<String> _istek(List<String> modeller, List<Object> mesajlar, AiAyar ayar) async {
    final http.Response yanit;
    try {
      yanit = await http
          .post(
            _adres,
            headers: {
              'Authorization': 'Bearer ${Anahtar.deger}',
              'Content-Type': 'application/json',
              'X-Title': 'YKS Asistani',
            },
            body: jsonEncode({
              'models': modeller,
              'max_tokens': ayar.azamiToken,
              if (ayar.azDusun) 'reasoning': {'effort': 'low'},
              'messages': mesajlar,
            }),
          )
          .timeout(ayar.sure);
    } on TimeoutException {
      throw const _Yogun(AiHatasi('Sunucu çok yavaş, tekrar dene.'));
    } catch (_) {
      throw const AiHatasi('Bağlantı kurulamadı. İnternetini kontrol et.');
    }

    if (yanit.statusCode == 401) {
      // Anahtar silinmiş ya da iptal edilmiş: yeniden giriş istenir.
      await Anahtar.sil();
      throw const AiHatasi('Oturumun sona erdi, tekrar giriş yap.');
    }
    if (yanit.statusCode == 402) {
      throw const AiHatasi('OpenRouter hesabında kredi gerekiyor. Ücretsiz modeller için hesabını kontrol et.');
    }
    // Günlük ücretsiz hak bittiyse başka modeli denemek de boşa gider.
    if (yanit.statusCode == 429 && utf8.decode(yanit.bodyBytes).contains('per-day')) {
      throw const AiHatasi('Bugünkü ücretsiz soru hakkın bitti (günde ~50). Yarın tekrar dene.');
    }
    // 403: bazı modeller bölge/denetim nedeniyle reddediyor; sıradakine geç.
    if (yanit.statusCode == 429 || yanit.statusCode == 403 || yanit.statusCode >= 500 || yanit.statusCode == 404) {
      throw const _Yogun(AiHatasi('Şu an çok yoğun, biraz bekleyip tekrar dene.'));
    }
    if (yanit.statusCode != 200) {
      throw AiHatasi('Sunucu hatası (${yanit.statusCode}).');
    }
    final govde = jsonDecode(utf8.decode(yanit.bodyBytes));
    final icerik = govde['choices']?[0]?['message']?['content'];
    if (icerik is! String || icerik.trim().isEmpty) {
      throw const _Yogun(AiHatasi('Boş cevap geldi, tekrar dene.'));
    }
    return icerik.trim();
  }

  /// Cevaptaki ilk { ... } bloğunu JSON olarak çözer; olmazsa null.
  /// Model LaTeX'i tek ters bölüyle yazarsa (\( \frac ...) JSON bozulur; bir kez onarmayı dener.
  static Map<String, dynamic>? jsonAyikla(String metin) {
    final bas = metin.indexOf('{');
    final son = metin.lastIndexOf('}');
    if (bas < 0 || son <= bas) return null;
    final ham = metin.substring(bas, son + 1);
    for (final aday in [ham, _latexOnar(ham)]) {
      try {
        final j = jsonDecode(aday);
        if (j is Map<String, dynamic>) return j;
      } catch (_) {}
    }
    return null;
  }

  /// "\\" çiftlerine dokunmaz; LaTeX komutu (\frac, \times) ya da \( \[ gibi
  /// işaretlerden önceki tek ters bölüyü ikiler.
  static String _latexOnar(String s) => s.replaceAllMapped(
        RegExp(r'\\\\|\\(?=[a-zA-Z]{2,}|[()\[\]{},;!%& ^_])'),
        (_) => r'\\',
      );

  /// Fotoğrafı en fazla 1280 px'e küçültüp base64 JPEG yapar (ayrı isolate'ta).
  static Future<String> resimHazirla(Uint8List bytes) => compute(_kucult, bytes);

  static String _kucult(Uint8List bytes) {
    final r = img.decodeImage(bytes);
    if (r == null) return base64Encode(bytes);
    final k = (r.width > 1280 || r.height > 1280)
        ? img.copyResize(r,
            width: r.width >= r.height ? 1280 : null,
            height: r.height > r.width ? 1280 : null)
        : r;
    return base64Encode(img.encodeJpg(k, quality: 82));
  }
}
