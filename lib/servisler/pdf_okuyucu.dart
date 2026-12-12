import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:pdfrx/pdfrx.dart';

class PdfIcerik {
  final String ad;
  final int sayfaSayisi, bas, son;
  final String metin; // metinli PDF
  final List<String> resimler; // taranmış PDF: base64 JPEG sayfalar
  final bool kirpildi;
  const PdfIcerik(this.ad, this.sayfaSayisi, this.bas, this.son, this.metin, this.resimler, this.kirpildi);
  bool get resimli => resimler.isNotEmpty;
}

class PdfOkuyucu {
  static const azamiKarakter = 25000;
  static const azamiResim = 4;

  /// [bas]-[son] (1'den başlar, dahil) sayfalarını okur.
  static Future<PdfIcerik> oku(Uint8List veri, String ad, {int bas = 1, int? son}) async {
    final belge = await PdfDocument.openData(veri, sourceName: ad);
    try {
      final toplam = belge.pages.length;
      final b = bas.clamp(1, toplam);
      final s = (son ?? toplam).clamp(b, toplam);

      final metin = StringBuffer();
      for (var i = b; i <= s && metin.length < azamiKarakter; i++) {
        final t = (await belge.pages[i - 1].loadText())?.fullText.trim() ?? '';
        if (t.isNotEmpty) metin.write('\n--- Sayfa $i ---\n$t\n');
      }

      // Sayfa başına ortalama 40 karakterden azsa taranmış kabul et, resim gönder.
      if (metin.length < 40 * (s - b + 1)) {
        final resimler = <String>[];
        for (var i = b; i <= s && resimler.length < azamiResim; i++) {
          final sayfa = belge.pages[i - 1];
          final olcek = 1400 / sayfa.width; // uzun kenar ~1400 px civarı
          final r = await sayfa.render(fullWidth: sayfa.width * olcek, fullHeight: sayfa.height * olcek);
          if (r == null) continue;
          resimler.add(await compute(_jpeg, (r.width, r.height, r.pixels)));
          r.dispose();
        }
        return PdfIcerik(ad, toplam, b, s, '', resimler, s - b + 1 > azamiResim);
      }

      final m = metin.toString();
      final kirp = m.length > azamiKarakter;
      return PdfIcerik(ad, toplam, b, s, kirp ? m.substring(0, azamiKarakter) : m, const [], kirp);
    } finally {
      await belge.dispose();
    }
  }

  static String _jpeg((int, int, Uint8List) g) {
    final (w, h, bgra) = g;
    final resim = img.Image.fromBytes(
        width: w, height: h, bytes: bgra.buffer, numChannels: 4, order: img.ChannelOrder.bgra);
    return base64Encode(img.encodeJpg(resim, quality: 80));
  }
}
