import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../bilesenler/sohbet_paneli.dart';
import '../servisler/ai.dart';
import '../servisler/pdf_okuyucu.dart';
import '../talimatlar.dart';
import '../tema.dart';
import 'test_ekrani.dart';

/// PDF seç → özet, konu anlatımı, PDF'ten soru üretme ve PDF hakkında sohbet.
class PdfEkrani extends StatefulWidget {
  const PdfEkrani({super.key});
  @override
  State<PdfEkrani> createState() => _PdfEkraniState();
}

class _PdfEkraniState extends State<PdfEkrani> {
  Uint8List? _veri;
  PdfIcerik? _icerik;
  bool _okunuyor = false;
  int _oturum = 0;

  Future<void> _sec() async {
    final secim = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: ['pdf']);
    if (secim.isEmpty) return;
    final dosya = secim.first;
    _veri = await dosya.readAsBytes();
    await _oku(dosya.name);
  }

  Future<void> _oku(String ad, {int bas = 1, int? son}) async {
    setState(() => _okunuyor = true);
    try {
      final icerik = await PdfOkuyucu.oku(_veri!, ad, bas: bas, son: son);
      setState(() {
        _icerik = icerik;
        _oturum++;
      });
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('PDF açılamadı. Şifreli ya da bozuk olabilir.')));
      }
    } finally {
      if (mounted) setState(() => _okunuyor = false);
    }
  }

  Future<void> _aralikSec() async {
    final i = _icerik!;
    var aralik = RangeValues(i.bas.toDouble(), i.son.toDouble());
    final sonuc = await showDialog<RangeValues>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, yenile) => AlertDialog(
          title: const Text('Sayfa aralığı'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('${aralik.start.round()} – ${aralik.end.round()}. sayfalar',
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
            RangeSlider(
              values: aralik,
              min: 1,
              max: i.sayfaSayisi.toDouble().clamp(2, double.infinity),
              divisions: (i.sayfaSayisi - 1).clamp(1, 1000),
              onChanged: (v) => yenile(() => aralik = v),
            ),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c), child: const Text('Vazgeç')),
            FilledButton(onPressed: () => Navigator.pop(c, aralik), child: const Text('Oku')),
          ],
        ),
      ),
    );
    if (sonuc != null) await _oku(i.ad, bas: sonuc.start.round(), son: sonuc.end.round());
  }

  void _soruUret() {
    final i = _icerik!;
    testiBaslat(
      context,
      () => soruUret(
        ders: 'PDF',
        konu: i.ad,
        zorluk: 'Orta',
        adet: 5,
        kaynak: i.resimli ? '(Ekteki PDF sayfaları)' : i.metin,
        resimler: i.resimler,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final i = _icerik;
    return Scaffold(
      appBar: AppBar(
        title: const Text('PDF ile Çalış', style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          if (i != null) IconButton(tooltip: 'Başka PDF', icon: const Icon(Icons.upload_file_rounded), onPressed: _sec),
        ],
      ),
      body: _okunuyor
          ? const Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
              CircularProgressIndicator(),
              SizedBox(height: 14),
              Text('PDF okunuyor...'),
            ]))
          : i == null
              ? _Bos(onSec: _sec)
              : Column(children: [
                  Container(
                    margin: const EdgeInsets.fromLTRB(12, 4, 12, 4),
                    padding: const EdgeInsets.fromLTRB(14, 8, 6, 8),
                    decoration: BoxDecoration(
                        color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: Renk.golge()),
                    child: Row(children: [
                      const Icon(Icons.picture_as_pdf_rounded, color: Renk.kirmizi),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(i.ad, maxLines: 1, overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w800)),
                          Text(
                            'Sayfa ${i.bas}–${i.son} / ${i.sayfaSayisi}'
                            '${i.resimli ? ' · taranmış (ilk ${i.resimler.length} sayfa)' : ''}'
                            '${i.kirpildi && !i.resimli ? ' · çok uzun, kısaltıldı' : ''}',
                            style: const TextStyle(color: Renk.soluk, fontSize: 12.5),
                          ),
                        ]),
                      ),
                      IconButton(tooltip: 'Sayfa aralığı', icon: const Icon(Icons.tune_rounded), onPressed: _aralikSec),
                      IconButton.filledTonal(
                          tooltip: 'Bu PDF\'ten test', icon: const Icon(Icons.quiz_rounded), onPressed: _soruUret),
                    ]),
                  ),
                  Expanded(
                    child: SohbetPaneli(
                      key: ValueKey(_oturum),
                      sistem: () => i.resimli ? Talimat.pdfResimli : Talimat.pdf(i.metin),
                      ilkIstek: Mesaj(
                        'user',
                        'Bu PDF\'i kısaca özetle: ana konu, önemli başlıklar ve YKS için kritik noktalar.',
                        resimler: i.resimler,
                        kalici: true,
                      ),
                      hizli: const ['Konuyu baştan anlat', 'Önemli noktaları madde madde yaz', 'Formülleri çıkar', 'Bana soru sor'],
                      fotograf: false,
                      ipucu: 'PDF hakkında sor...',
                    ),
                  ),
                ]),
    );
  }
}

class _Bos extends StatelessWidget {
  final VoidCallback onSec;
  const _Bos({required this.onSec});
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 110,
              height: 110,
              decoration: const BoxDecoration(shape: BoxShape.circle, gradient: Renk.gradyan),
              child: const Icon(Icons.picture_as_pdf_rounded, color: Colors.white, size: 54),
            ),
            const SizedBox(height: 18),
            const Text('Ders notunu ya da kitabını yükle',
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: Renk.koyuPembe)),
            const SizedBox(height: 8),
            const Text(
              'Özetlerim, konuyu anlatırım, içinden soru hazırlarım ve sorularını cevaplarım.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Renk.soluk),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              style: FilledButton.styleFrom(minimumSize: const Size(220, 52)),
              icon: const Icon(Icons.upload_file_rounded),
              label: const Text('PDF seç'),
              onPressed: onSec,
            ),
          ]),
        ),
      );
}
