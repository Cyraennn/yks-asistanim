import 'package:flutter/material.dart';

import '../bilesenler/sohbet_paneli.dart';
import '../servisler/ai.dart';
import '../talimatlar.dart';
import '../tema.dart';
import '../veri/konular.dart';
import 'test_ekrani.dart';

/// Ders → konu listesi → konu anlatımı.
class KonuEkrani extends StatelessWidget {
  const KonuEkrani({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Konular', style: TextStyle(fontWeight: FontWeight.w800))),
      body: GridView.builder(
        padding: const EdgeInsets.all(14),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2, mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: 1.35),
        itemCount: dersler.length,
        itemBuilder: (_, i) {
          final d = dersler[i];
          final renk = Renk.pasteller[i % Renk.pasteller.length];
          return InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => _KonuListesi(d))),
            child: Ink(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: LinearGradient(colors: renk),
                boxShadow: Renk.golge(),
              ),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Text(d.simge, style: const TextStyle(fontSize: 34)),
                const SizedBox(height: 6),
                Text(d.ad, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: Renk.yazi)),
                Text('${d.tyt.length + d.ayt.length} konu', style: const TextStyle(color: Renk.soluk)),
              ]),
            ),
          );
        },
      ),
    );
  }
}

class _KonuListesi extends StatelessWidget {
  final Ders ders;
  const _KonuListesi(this.ders);

  @override
  Widget build(BuildContext context) {
    Widget bolum(String baslik, List<String> konular) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 6),
              child: Text(baslik,
                  style: const TextStyle(fontWeight: FontWeight.w800, color: Renk.koyuPembe, fontSize: 15)),
            ),
            for (final k in konular)
              Card(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                color: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                child: ListTile(
                  title: Text(k, style: const TextStyle(fontWeight: FontWeight.w600)),
                  trailing: const Icon(Icons.chevron_right_rounded, color: Renk.soluk),
                  onTap: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => KonuAnlatim(ders.ad, k, baslik))),
                ),
              ),
          ],
        );

    return Scaffold(
      appBar: AppBar(title: Text('${ders.simge} ${ders.ad}')),
      body: ListView(padding: const EdgeInsets.only(bottom: 20), children: [
        if (ders.tyt.isNotEmpty) bolum('TYT', ders.tyt),
        if (ders.ayt.isNotEmpty) bolum('AYT', ders.ayt),
      ]),
    );
  }
}

/// Seçilen konunun anlatımı; altta takip soruları ve "test yap" düğmesi.
class KonuAnlatim extends StatelessWidget {
  final String ders, konu, seviye;
  const KonuAnlatim(this.ders, this.konu, this.seviye, {super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(konu, overflow: TextOverflow.ellipsis),
        actions: [
          TextButton.icon(
            icon: const Icon(Icons.quiz_rounded),
            label: const Text('Test'),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => TestKurulum(ders: ders, konu: konu)),
            ),
          ),
        ],
      ),
      body: SohbetPaneli(
        sistem: () => Talimat.konu(ders, konu, seviye),
        ilkIstek: Mesaj('user', '"$konu" konusunu anlat.'),
        hizli: const ['Daha basit anlat', 'Bir örnek daha çöz', 'Formülleri özetle', 'Bana soru sor'],
        ipucu: 'Anlamadığın yeri sor...',
      ),
    );
  }
}
