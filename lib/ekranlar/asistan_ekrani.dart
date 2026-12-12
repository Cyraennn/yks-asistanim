import 'package:flutter/material.dart';

import '../bilesenler/sohbet_paneli.dart';
import '../servisler/depo.dart';
import '../talimatlar.dart';
import '../tema.dart';
import '../veri/konular.dart';

/// Yazılı asistan: ders + mod seçilir, soru yazılır ya da fotoğrafı çekilir.
class AsistanEkrani extends StatefulWidget {
  const AsistanEkrani({super.key});
  @override
  State<AsistanEkrani> createState() => _AsistanEkraniState();
}

class _AsistanEkraniState extends State<AsistanEkrani> {
  String _ders = Depo.metin('ders', 'Matematik');
  String _mod = 'anlat';
  int _oturum = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('YKS Asistanım', style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          IconButton(
            tooltip: 'Yeni sohbet',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => setState(() => _oturum++),
          ),
        ],
      ),
      body: Column(children: [
        SizedBox(
          height: 46,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            children: [
              for (final d in dersAdlari)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 4),
                  child: ChoiceChip(
                    label: Text(d),
                    selected: d == _ders,
                    onSelected: (_) {
                      setState(() => _ders = d);
                      Depo.metinKaydet('ders', d);
                    },
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
          child: SegmentedButton<String>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: 'anlat', label: Text('Anlat'), icon: Icon(Icons.school_rounded)),
              ButtonSegment(value: 'ipucu', label: Text('İpucu'), icon: Icon(Icons.lightbulb_rounded)),
              ButtonSegment(value: 'coz', label: Text('Çöz'), icon: Icon(Icons.task_alt_rounded)),
            ],
            selected: {_mod},
            onSelectionChanged: (s) => setState(() => _mod = s.first),
          ),
        ),
        Expanded(
          child: SohbetPaneli(
            key: ValueKey(_oturum),
            sistem: () => Talimat.asistan(_ders, _mod),
            ipucu: 'Sorunu yaz ya da fotoğrafını çek...',
            bos: const _Karsilama(),
          ),
        ),
      ]),
    );
  }
}

class _Karsilama extends StatelessWidget {
  const _Karsilama();
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(28),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Avatar(boyut: 72),
          const SizedBox(height: 16),
          const Text('Merhaba! 🌸',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Renk.koyuPembe)),
          const SizedBox(height: 8),
          Text(
            'Dersi ve modu seç, sonra sorunu yaz ya da 📷 ile fotoğrafını çek.\n\n'
            '• Anlat: konuyu baştan anlatırım\n'
            '• İpucu: çözümü vermeden yönlendiririm\n'
            '• Çöz: adım adım çözerim',
            textAlign: TextAlign.center,
            style: TextStyle(color: Renk.yazi.withValues(alpha: 0.75), height: 1.5),
          ),
        ]),
      );
}
