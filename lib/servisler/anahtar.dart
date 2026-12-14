import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

import 'ai.dart' show AiHatasi;

/// Kullanıcının kendi OpenRouter anahtarı.
///
/// Uygulamada gömülü anahtar YOK: her kullanıcı kendi ücretsiz OpenRouter
/// hesabıyla giriş yapar (ya da anahtarını elle yapıştırır). Böylece günlük
/// ücretsiz kota kişiye özel olur ve geliştiricinin hesabı kötüye kullanılamaz.
/// Anahtar telefonda şifreli depoda (Android Keystore) saklanır.
class Anahtar {
  static const _depo = FlutterSecureStorage();
  static const _ad = 'openrouter_anahtar';
  static String? _deger;

  static String? get deger => _deger;

  /// Giriş durumu; uygulama bunu dinleyip giriş ekranı ↔ ana sayfa arasında geçer.
  static final girisli = ValueNotifier<bool>(false);

  /// Uygulama açılırken bir kez çağrılır.
  static Future<void> yukle() async {
    try {
      _deger = await _depo.read(key: _ad);
    } catch (_) {
      _deger = null; // Depo bozulduysa yeniden giriş istenir.
    }
    girisli.value = (_deger ?? '').isNotEmpty;
  }

  static Future<void> kaydet(String anahtar) async {
    _deger = anahtar.trim();
    await _depo.write(key: _ad, value: _deger);
    girisli.value = true;
  }

  static Future<void> sil() async {
    _deger = null;
    girisli.value = false;
    await _depo.delete(key: _ad);
  }

  /// Elle girilen anahtarı basitçe doğrular: OpenRouter'a "bu anahtar kimin" diye sorar.
  static Future<void> elleGir(String anahtar) async {
    final a = anahtar.trim();
    if (!a.startsWith('sk-or-')) {
      throw const AiHatasi('Anahtar "sk-or-" ile başlamalı.');
    }
    final http.Response y;
    try {
      y = await http.get(Uri.parse('https://openrouter.ai/api/v1/key'),
          headers: {'Authorization': 'Bearer $a'}).timeout(const Duration(seconds: 20));
    } catch (_) {
      throw const AiHatasi('Bağlantı kurulamadı. İnternetini kontrol et.');
    }
    if (y.statusCode == 401 || y.statusCode == 403) {
      throw const AiHatasi('Anahtar geçersiz. OpenRouter\'dan kopyaladığın anahtarı kontrol et.');
    }
    if (y.statusCode != 200) throw AiHatasi('OpenRouter hatası (${y.statusCode}).');
    await kaydet(a);
  }

  // ---------------------------------------------------------------- OAuth PKCE

  static HttpServer? _sunucu;

  /// "OpenRouter ile giriş yap" akışı (resmi OAuth PKCE).
  ///
  /// 1. Telefonda localhost'ta geçici küçük bir sunucu açılır.
  /// 2. Tarayıcıda OpenRouter giriş sayfası açılır; kullanıcı giriş yapıp izin verir.
  /// 3. OpenRouter tarayıcıyı http://localhost:PORT/callback?code=... adresine yönlendirir,
  ///    geçici sunucu kodu yakalar.
  /// 4. Kod + doğrulayıcı OpenRouter'a gönderilir, karşılığında kullanıcının anahtarı gelir.
  static Future<void> openRouterIleGiris() async {
    await girisIptal();

    final dogrulayici = _rastgele(64);
    final meydan = base64Url.encode(sha256.convert(ascii.encode(dogrulayici)).bytes).replaceAll('=', '');
    final durum = _rastgele(24);

    final sunucu = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    _sunucu = sunucu;
    final geriDonus = 'http://localhost:${sunucu.port}/callback';

    final kodBekle = Completer<String>();
    sunucu.listen((istek) async {
      final q = istek.uri.queryParameters;
      if (istek.uri.path != '/callback') {
        istek.response.statusCode = 404;
        await istek.response.close();
        return;
      }
      final basarili = q['code'] != null && (q['state'] == null || q['state'] == durum);
      istek.response.headers.contentType = ContentType.html;
      istek.response.write(_sonucSayfasi(basarili));
      await istek.response.close();
      if (!kodBekle.isCompleted) {
        basarili
            ? kodBekle.complete(q['code']!)
            : kodBekle.completeError(const AiHatasi('Giriş iptal edildi ya da reddedildi.'));
      }
    });

    final adres = Uri.https('openrouter.ai', '/auth', {
      'callback_url': geriDonus,
      'code_challenge': meydan,
      'code_challenge_method': 'S256',
      'state': durum,
      'key_label': 'YKS Asistanım',
    });

    try {
      final acildi = await launchUrl(adres, mode: LaunchMode.externalApplication);
      if (!acildi) throw const AiHatasi('Tarayıcı açılamadı.');

      final kod = await kodBekle.future.timeout(
        const Duration(minutes: 10),
        onTimeout: () => throw const AiHatasi('Giriş zaman aşımına uğradı, tekrar dene.'),
      );

      final y = await http
          .post(
            Uri.parse('https://openrouter.ai/api/v1/auth/keys'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'code': kod, 'code_verifier': dogrulayici, 'code_challenge_method': 'S256'}),
          )
          .timeout(const Duration(seconds: 30));
      if (y.statusCode != 200) throw AiHatasi('Anahtar alınamadı (${y.statusCode}). Tekrar dene.');
      final anahtar = jsonDecode(utf8.decode(y.bodyBytes))['key'];
      if (anahtar is! String || anahtar.isEmpty) throw const AiHatasi('Anahtar alınamadı. Tekrar dene.');
      await kaydet(anahtar);
    } on AiHatasi {
      rethrow;
    } on TimeoutException {
      throw const AiHatasi('OpenRouter cevap vermedi, tekrar dene.');
    } on SocketException {
      throw const AiHatasi('Bağlantı kurulamadı. İnternetini kontrol et.');
    } finally {
      await girisIptal();
    }
  }

  // ---------------------------------------------------------------- Yedek: kodla giriş

  static String? _kodDogrulayici;

  /// Yedek yol: geri dönüş adresi olmadan giriş sayfası açılır, OpenRouter
  /// kodu ekranda gösterir; kullanıcı kodu kopyalayıp uygulamaya yapıştırır.
  static Future<void> kodlaGirisBaslat() async {
    final dogrulayici = _rastgele(64);
    _kodDogrulayici = dogrulayici;
    final meydan = base64Url.encode(sha256.convert(ascii.encode(dogrulayici)).bytes).replaceAll('=', '');
    final adres = Uri.https('openrouter.ai', '/auth', {
      'code_challenge': meydan,
      'code_challenge_method': 'S256',
      'key_label': 'YKS Asistanım',
    });
    final acildi = await launchUrl(adres, mode: LaunchMode.externalApplication);
    if (!acildi) throw const AiHatasi('Tarayıcı açılamadı.');
  }

  static Future<void> kodlaGirisBitir(String kod) async {
    final dogrulayici = _kodDogrulayici;
    if (dogrulayici == null) throw const AiHatasi('Önce "Kodu al" butonuna bas.');
    final k = kod.trim();
    if (k.isEmpty) throw const AiHatasi('Kodu yapıştır.');
    final http.Response y;
    try {
      y = await http
          .post(
            Uri.parse('https://openrouter.ai/api/v1/auth/keys'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'code': k, 'code_verifier': dogrulayici, 'code_challenge_method': 'S256'}),
          )
          .timeout(const Duration(seconds: 30));
    } catch (_) {
      throw const AiHatasi('Bağlantı kurulamadı. İnternetini kontrol et.');
    }
    if (y.statusCode != 200) throw const AiHatasi('Kod geçersiz ya da süresi doldu (10 dk). "Kodu al" ile yeniden dene.');
    final anahtar = jsonDecode(utf8.decode(y.bodyBytes))['key'];
    if (anahtar is! String || anahtar.isEmpty) throw const AiHatasi('Anahtar alınamadı. Tekrar dene.');
    _kodDogrulayici = null;
    await kaydet(anahtar);
  }

  static Future<void> girisIptal() async {
    final s = _sunucu;
    _sunucu = null;
    await s?.close(force: true);
  }

  static String _rastgele(int uzunluk) {
    const harfler = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~';
    final r = Random.secure();
    return List.generate(uzunluk, (_) => harfler[r.nextInt(harfler.length)]).join();
  }

  /// Tarayıcıda gösterilen sayfa. Buton yksasistani:// bağlantısıyla uygulamaya geri döndürür.
  static String _sonucSayfasi(bool basarili) => '''
<!doctype html><html lang="tr"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>YKS Asistanım</title>
<style>body{font-family:system-ui,sans-serif;background:#FFF1F6;color:#3B1F2B;display:flex;
min-height:90vh;align-items:center;justify-content:center;text-align:center;padding:24px}
a{display:inline-block;margin-top:20px;background:#EC4899;color:#fff;padding:14px 26px;
border-radius:16px;text-decoration:none;font-weight:700}</style></head><body><div>
<h2>${basarili ? '✅ Giriş tamam!' : '❌ Giriş yapılamadı'}</h2>
<p>${basarili ? 'Uygulamaya dönebilirsin.' : 'Uygulamaya dönüp tekrar deneyebilirsin.'}</p>
<a href="yksasistani://giris">Uygulamaya dön</a></div></body></html>''';
}
