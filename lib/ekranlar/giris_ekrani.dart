import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../servisler/ai.dart' show AiHatasi;
import '../servisler/anahtar.dart';
import '../tema.dart';

/// İlk açılışta (ya da anahtar geçersiz olunca) gösterilir.
/// Kullanıcı kendi ücretsiz OpenRouter hesabıyla giriş yapar.
class GirisEkrani extends StatefulWidget {
  final VoidCallback girisYapildi;
  const GirisEkrani({super.key, required this.girisYapildi});

  @override
  State<GirisEkrani> createState() => _GirisEkraniState();
}

class _GirisEkraniState extends State<GirisEkrani> {
  final _anahtarKutusu = TextEditingController();
  final _kodKutusu = TextEditingController();
  bool _bekliyor = false;
  bool _elle = false;
  bool _kodla = false;
  String? _hata;

  @override
  void dispose() {
    Anahtar.girisIptal();
    _anahtarKutusu.dispose();
    _kodKutusu.dispose();
    super.dispose();
  }

  Future<void> _calistir(Future<void> Function() is_) async {
    setState(() {
      _bekliyor = true;
      _hata = null;
    });
    try {
      await is_();
      if (mounted) widget.girisYapildi();
    } on AiHatasi catch (e) {
      if (mounted) setState(() => _hata = e.mesaj);
    } catch (_) {
      if (mounted) setState(() => _hata = 'Beklenmeyen bir hata oldu, tekrar dene.');
    } finally {
      if (mounted) setState(() => _bekliyor = false);
    }
  }

  /// Tarayıcı açma gibi, başarıda ekran değiştirmeyen işler için.
  Future<void> _calistirSessiz(Future<void> Function() is_) async {
    setState(() => _hata = null);
    try {
      await is_();
    } on AiHatasi catch (e) {
      if (mounted) setState(() => _hata = e.mesaj);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 40, 24, 24),
          children: [
            Container(
              width: 84,
              height: 84,
              alignment: Alignment.center,
              decoration: BoxDecoration(gradient: Renk.gradyan, shape: BoxShape.circle, boxShadow: Renk.golge(1.5)),
              child: const Icon(Icons.school_rounded, color: Colors.white, size: 44),
            ),
            const SizedBox(height: 20),
            const Text('YKS Asistanım',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: Renk.koyuPembe)),
            const SizedBox(height: 10),
            const Text(
              'Asistan, soru çözme ve test üretme için yapay zekâ kullanır. '
              'Bunun için ücretsiz bir OpenRouter hesabıyla giriş yapman yeterli.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15, color: Renk.yazi, height: 1.4),
            ),
            const SizedBox(height: 22),
            _Madde(Icons.money_off_rounded, 'Tamamen ücretsiz', 'Kredi kartı gerekmez, ücretsiz modeller kullanılır.'),
            _Madde(Icons.lock_rounded, 'Anahtarın sadece sende', 'Telefonunda şifreli saklanır, başka yere gönderilmez.'),
            _Madde(Icons.today_rounded, 'Günlük ücretsiz hak', 'Ücretsiz hesapta günde yaklaşık 50 soru hakkın olur.'),
            const SizedBox(height: 22),
            FilledButton.icon(
              onPressed: _bekliyor ? null : () => _calistir(Anahtar.openRouterIleGiris),
              icon: _bekliyor && !_elle
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.login_rounded),
              label: Text(_bekliyor && !_elle && !_kodla ? 'Tarayıcıda giriş bekleniyor…' : 'OpenRouter ile giriş yap'),
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
            ),
            if (_bekliyor && !_elle && !_kodla)
              TextButton(
                onPressed: () {
                  Anahtar.girisIptal();
                  setState(() => _bekliyor = false);
                },
                child: const Text('İptal'),
              ),
            const SizedBox(height: 6),
            TextButton(
              onPressed: () {
                Anahtar.girisIptal();
                setState(() {
                  _bekliyor = false;
                  _kodla = !_kodla;
                  _elle = false;
                });
              },
              child: Text(_kodla ? 'Vazgeç' : 'Tarayıcıdan geri dönemedim, kodla giriş yap'),
            ),
            if (_kodla) ...[
              const Text('1) "Kodu al"a bas, OpenRouter\'da giriş yapıp izin ver.\n2) Ekranda çıkan kodu kopyala, buraya yapıştır.',
                  style: TextStyle(color: Renk.yazi, height: 1.4)),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _bekliyor ? null : () => _calistirSessiz(Anahtar.kodlaGirisBaslat),
                icon: const Icon(Icons.open_in_new_rounded),
                label: const Text('Kodu al'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _kodKutusu,
                autocorrect: false,
                enableSuggestions: false,
                decoration: InputDecoration(
                  hintText: 'Kodu buraya yapıştır',
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: _bekliyor ? null : () => _calistir(() => Anahtar.kodlaGirisBitir(_kodKutusu.text)),
                child: Text(_bekliyor ? 'Kontrol ediliyor…' : 'Giriş yap'),
              ),
            ],
            TextButton(
              onPressed: _bekliyor ? null : () => setState(() {
                _elle = !_elle;
                _kodla = false;
              }),
              child: Text(_elle ? 'Vazgeç' : 'Anahtarım var, elle gireceğim'),
            ),
            if (_elle) ...[
              TextField(
                controller: _anahtarKutusu,
                autocorrect: false,
                enableSuggestions: false,
                obscureText: true,
                decoration: InputDecoration(
                  hintText: 'sk-or-v1-…',
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
              const SizedBox(height: 10),
              FilledButton(
                onPressed: _bekliyor ? null : () => _calistir(() => Anahtar.elleGir(_anahtarKutusu.text)),
                child: Text(_bekliyor ? 'Kontrol ediliyor…' : 'Kaydet'),
              ),
              TextButton.icon(
                onPressed: () => launchUrl(Uri.parse('https://openrouter.ai/settings/keys'),
                    mode: LaunchMode.externalApplication),
                icon: const Icon(Icons.open_in_new_rounded, size: 18),
                label: const Text('Anahtarımı nereden alırım?'),
              ),
            ],
            if (_hata != null) ...[
              const SizedBox(height: 12),
              Text(_hata!, textAlign: TextAlign.center, style: const TextStyle(color: Renk.kirmizi, fontWeight: FontWeight.w600)),
            ],
            const SizedBox(height: 18),
            const Text(
              'OpenRouter, birçok yapay zekâ modeline tek hesapla erişim sağlayan bir hizmettir. '
              'Giriş sırasında açılan sayfada uygulamaya izin vermen yeterli.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: Renk.soluk, height: 1.4),
            ),
          ],
        ),
      ),
    );
  }
}

class _Madde extends StatelessWidget {
  final IconData ikon;
  final String baslik, aciklama;
  const _Madde(this.ikon, this.baslik, this.aciklama);

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: Renk.golge()),
        child: Row(children: [
          Icon(ikon, color: Renk.pembe),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(baslik, style: const TextStyle(fontWeight: FontWeight.w800, color: Renk.yazi)),
              Text(aciklama, style: const TextStyle(fontSize: 13, color: Renk.soluk)),
            ]),
          ),
        ]),
      );
}
