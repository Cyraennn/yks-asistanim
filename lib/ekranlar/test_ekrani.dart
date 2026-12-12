import 'package:flutter/material.dart';
import 'package:gpt_markdown/gpt_markdown.dart';

import '../bilesenler/sohbet_paneli.dart';
import '../servisler/ai.dart';
import '../servisler/depo.dart';
import '../talimatlar.dart';
import '../tema.dart';
import '../veri/konular.dart';

const _harfler = ['A', 'B', 'C', 'D', 'E'];

/// Yapay zekâdan test sorusu üretir. JSON bozuksa bir kez daha dener.
Future<List<Soru>> soruUret({
  required String ders,
  required String konu,
  required String zorluk,
  required int adet,
  String? kaynak,
  List<String> resimler = const [],
}) async {
  final ai = AiServisi();
  final sistem = Talimat.soruUret(ders, konu, zorluk, adet, kaynak: kaynak);
  final ayar = resimler.isEmpty ? AiAyar.soru : AiAyar.soruResimli;
  for (var deneme = 0; deneme < 2; deneme++) {
    final cevap = await ai.sor(sistem, [Mesaj('user', '$adet soru hazırla.', resimler: resimler)], ayar: ayar);
    final liste = AiServisi.jsonAyikla(cevap)?['sorular'];
    if (liste is List) {
      final sorular = [
        for (final s in liste)
          if (s is Map<String, dynamic>) ?Soru.fromJson(s, ders: ders, konu: konu),
      ];
      if (sorular.isNotEmpty) return sorular;
    }
  }
  throw const AiHatasi('Sorular hazırlanamadı, tekrar dene.');
}

/// Sorular hazırlanırken bekleme ekranı gösterip test sayfasını açar.
Future<void> testiBaslat(BuildContext context, Future<List<Soru>> Function() uret) async {
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (_) => const AlertDialog(
      content: Row(children: [
        CircularProgressIndicator(),
        SizedBox(width: 18),
        Expanded(child: Text('Sorular hazırlanıyor...\nÜcretsiz modellerde 1-2 dakika sürebilir.')),
      ]),
    ),
  );
  try {
    final sorular = await uret();
    if (!context.mounted) return;
    Navigator.pop(context);
    Navigator.push(context, MaterialPageRoute(builder: (_) => TestCoz(sorular)));
  } on AiHatasi catch (e) {
    if (!context.mounted) return;
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.mesaj)));
  }
}

/// Test ayarları. Sekme olarak açılınca istatistik ve "Yanlışlarım" da görünür.
class TestKurulum extends StatefulWidget {
  final String? ders, konu;
  final bool sekme;
  const TestKurulum({super.key, this.ders, this.konu, this.sekme = false});
  @override
  State<TestKurulum> createState() => _TestKurulumState();
}

class _TestKurulumState extends State<TestKurulum> {
  late String _ders = widget.ders ?? 'Matematik';
  late String? _konu = widget.konu;
  String _zorluk = 'Orta';
  int _adet = 5;

  List<String> get _konular {
    final d = dersler.firstWhere((d) => d.ad == _ders);
    return [...d.tyt, ...d.ayt];
  }

  @override
  Widget build(BuildContext context) {
    final cozulen = Depo.cozulen;
    final basari = cozulen == 0 ? 0 : (Depo.dogruSayisi * 100 / cozulen).round();
    return Scaffold(
      appBar: AppBar(title: const Text('Soru Çöz', style: TextStyle(fontWeight: FontWeight.w800))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        if (widget.sekme) ...[
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(gradient: Renk.gradyan, borderRadius: BorderRadius.circular(22)),
            child: Row(children: [
              _Sayac('$cozulen', 'çözülen soru'),
              _Sayac('%$basari', 'başarı'),
              _Sayac('${Depo.yanlislar().length}', 'yanlış'),
            ]),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            icon: const Icon(Icons.replay_rounded),
            label: const Text('Yanlışlarım'),
            onPressed: () async {
              await Navigator.push(context, MaterialPageRoute(builder: (_) => const YanlislarEkrani()));
              setState(() {});
            },
          ),
          const SizedBox(height: 18),
        ],
        const Text('Ders', style: TextStyle(fontWeight: FontWeight.w800)),
        const SizedBox(height: 6),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final d in dersler)
            ChoiceChip(
              label: Text('${d.simge} ${d.ad}'),
              selected: d.ad == _ders,
              onSelected: (_) => setState(() {
                _ders = d.ad;
                _konu = null;
              }),
            ),
        ]),
        const SizedBox(height: 16),
        DropdownButtonFormField<String?>(
          key: ValueKey(_ders),
          initialValue: _konular.contains(_konu) ? _konu : null,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: 'Konu',
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          ),
          items: [
            const DropdownMenuItem(value: null, child: Text('Karışık (tüm konular)')),
            for (final k in _konular) DropdownMenuItem(value: k, child: Text(k)),
          ],
          onChanged: (k) => setState(() => _konu = k),
        ),
        const SizedBox(height: 16),
        const Text('Zorluk', style: TextStyle(fontWeight: FontWeight.w800)),
        const SizedBox(height: 6),
        SegmentedButton<String>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: 'Kolay', label: Text('Kolay')),
            ButtonSegment(value: 'Orta', label: Text('Orta')),
            ButtonSegment(value: 'Zor', label: Text('Zor')),
          ],
          selected: {_zorluk},
          onSelectionChanged: (s) => setState(() => _zorluk = s.first),
        ),
        const SizedBox(height: 16),
        Text('Soru sayısı: $_adet', style: const TextStyle(fontWeight: FontWeight.w800)),
        Slider(
          value: _adet.toDouble(),
          min: 3,
          max: 10,
          divisions: 7,
          label: '$_adet',
          onChanged: (v) => setState(() => _adet = v.round()),
        ),
        const SizedBox(height: 8),
        FilledButton.icon(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
          icon: const Icon(Icons.play_arrow_rounded),
          label: const Text('Testi başlat'),
          onPressed: () => testiBaslat(
            context,
            () => soruUret(ders: _ders, konu: _konu ?? 'karışık konular', zorluk: _zorluk, adet: _adet),
          ).then((_) => setState(() {})),
        ),
      ]),
    );
  }
}

class _Sayac extends StatelessWidget {
  final String deger, etiket;
  const _Sayac(this.deger, this.etiket);
  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(children: [
          Text(deger, style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900)),
          Text(etiket, style: const TextStyle(color: Colors.white70)),
        ]),
      );
}

/// Soruları tek tek gösterir; sonda sonuç ekranına geçer.
class TestCoz extends StatefulWidget {
  final List<Soru> sorular;
  const TestCoz(this.sorular, {super.key});
  @override
  State<TestCoz> createState() => _TestCozState();
}

class _TestCozState extends State<TestCoz> {
  late final List<int?> _cevaplar = List.filled(widget.sorular.length, null);
  int _sira = 0;

  Future<void> _bitir() async {
    final s = widget.sorular;
    final yanlis = [for (var i = 0; i < s.length; i++) if (_cevaplar[i] != null && _cevaplar[i] != s[i].dogru) s[i]];
    final dogru = [for (var i = 0; i < s.length; i++) if (_cevaplar[i] == s[i].dogru) s[i]];
    await Depo.yanlislariGuncelle(yanlis, dogru);
    await Depo.testKaydet(dogru.length, s.length);
    if (!mounted) return;
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => TestSonuc(s, _cevaplar)));
  }

  @override
  Widget build(BuildContext context) {
    final soru = widget.sorular[_sira];
    final son = _sira == widget.sorular.length - 1;
    return Scaffold(
      appBar: AppBar(title: Text('Soru ${_sira + 1} / ${widget.sorular.length}')),
      body: Column(children: [
        LinearProgressIndicator(value: (_sira + 1) / widget.sorular.length),
        Expanded(
          child: ListView(padding: const EdgeInsets.all(16), children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                  color: Colors.white, borderRadius: BorderRadius.circular(18), boxShadow: Renk.golge()),
              child: GptMarkdown(soru.soru, style: const TextStyle(fontSize: 16.5, color: Renk.yazi, height: 1.4)),
            ),
            const SizedBox(height: 14),
            for (var i = 0; i < 5; i++)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Material(
                  color: _cevaplar[_sira] == i ? Renk.balon : Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(color: _cevaplar[_sira] == i ? Renk.pembe : const Color(0xFFF3D1E1), width: 1.5),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => setState(() => _cevaplar[_sira] = _cevaplar[_sira] == i ? null : i),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(children: [
                        CircleAvatar(
                          radius: 15,
                          backgroundColor: _cevaplar[_sira] == i ? Renk.pembe : Renk.acik,
                          child: Text(_harfler[i],
                              style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: _cevaplar[_sira] == i ? Colors.white : Renk.koyuPembe)),
                        ),
                        const SizedBox(width: 12),
                        Expanded(child: GptMarkdown(soru.siklar[i], style: const TextStyle(fontSize: 15.5))),
                      ]),
                    ),
                  ),
                ),
              ),
          ]),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(children: [
              if (_sira > 0)
                Expanded(
                  child: OutlinedButton(onPressed: () => setState(() => _sira--), child: const Text('Önceki')),
                ),
              if (_sira > 0) const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: FilledButton(
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
                  onPressed: son ? _bitir : () => setState(() => _sira++),
                  child: Text(son ? 'Testi bitir' : (_cevaplar[_sira] == null ? 'Boş bırak' : 'Sonraki')),
                ),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}

class TestSonuc extends StatelessWidget {
  final List<Soru> sorular;
  final List<int?> cevaplar;
  const TestSonuc(this.sorular, this.cevaplar, {super.key});

  @override
  Widget build(BuildContext context) {
    var d = 0, y = 0;
    for (var i = 0; i < sorular.length; i++) {
      if (cevaplar[i] == null) continue;
      cevaplar[i] == sorular[i].dogru ? d++ : y++;
    }
    final b = sorular.length - d - y;
    final net = netHesapla(d, y);
    return Scaffold(
      appBar: AppBar(title: const Text('Sonuç')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(gradient: Renk.gradyan, borderRadius: BorderRadius.circular(22)),
          child: Column(children: [
            Text('Net: ${net.toStringAsFixed(2).replaceAll('.', ',')}',
                style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w900)),
            const SizedBox(height: 8),
            Row(children: [_Sayac('$d', 'doğru'), _Sayac('$y', 'yanlış'), _Sayac('$b', 'boş')]),
          ]),
        ),
        const SizedBox(height: 12),
        for (var i = 0; i < sorular.length; i++) _SoruKarti(sorular[i], cevap: cevaplar[i], no: i + 1),
      ]),
    );
  }
}

/// Sonuç ve "Yanlışlarım" ekranında bir sorunun özeti, çözümü ve "Açıkla" düğmesi.
class _SoruKarti extends StatelessWidget {
  final Soru soru;
  final int? cevap;
  final int no;
  final Widget? ek;
  const _SoruKarti(this.soru, {this.cevap, required this.no, this.ek});

  @override
  Widget build(BuildContext context) {
    final durum = cevap == null ? 'Boş' : (cevap == soru.dogru ? 'Doğru' : 'Yanlış');
    final renk = cevap == null ? Renk.soluk : (cevap == soru.dogru ? Renk.yesil : Renk.kirmizi);
    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.symmetric(vertical: 5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ExpansionTile(
        shape: const Border(),
        leading: CircleAvatar(backgroundColor: renk, child: Text('$no', style: const TextStyle(color: Colors.white))),
        title: Text(soru.soru, maxLines: 2, overflow: TextOverflow.ellipsis),
        subtitle: Text(
            '${ek == null ? '$durum · ' : ''}Doğru: ${_harfler[soru.dogru]}'
            '${cevap != null && cevap != soru.dogru ? ' · Senin: ${_harfler[cevap!]}' : ''}',
            style: TextStyle(color: renk, fontWeight: FontWeight.w700)),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GptMarkdown(soru.soru),
          const SizedBox(height: 6),
          for (var i = 0; i < 5; i++)
            GptMarkdown('**${_harfler[i]})** ${soru.siklar[i]}',
                style: TextStyle(color: i == soru.dogru ? Renk.yesil : Renk.yazi)),
          const Divider(),
          const Text('Çözüm', style: TextStyle(fontWeight: FontWeight.w800, color: Renk.koyuPembe)),
          GptMarkdown(soru.cozum),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(Icons.chat_rounded),
                label: const Text('Asistana açtır'),
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => _Acikla(soru, cevap))),
              ),
            ),
            if (ek != null) ...[const SizedBox(width: 8), ek!],
          ]),
        ],
      ),
    );
  }
}

class _Acikla extends StatelessWidget {
  final Soru soru;
  final int? cevap;
  const _Acikla(this.soru, this.cevap);

  @override
  Widget build(BuildContext context) {
    final siklar = [for (var i = 0; i < 5; i++) '${_harfler[i]}) ${soru.siklar[i]}'].join('\n');
    final istek = 'Soru: ${soru.soru}\n$siklar\n'
        'Doğru cevap: ${_harfler[soru.dogru]}'
        '${cevap != null ? '\nBenim cevabım: ${_harfler[cevap!]}' : ''}';
    return Scaffold(
      appBar: AppBar(title: const Text('Soruyu açıkla')),
      body: SohbetPaneli(
        sistem: () => Talimat.yanlisAc,
        ilkIstek: Mesaj('user', istek),
        hizli: const ['Daha basit anlat', 'Benzer bir soru sor'],
      ),
    );
  }
}

class YanlislarEkrani extends StatefulWidget {
  const YanlislarEkrani({super.key});
  @override
  State<YanlislarEkrani> createState() => _YanlislarEkraniState();
}

class _YanlislarEkraniState extends State<YanlislarEkrani> {
  @override
  Widget build(BuildContext context) {
    final liste = Depo.yanlislar();
    return Scaffold(
      appBar: AppBar(title: Text('Yanlışlarım (${liste.length})')),
      floatingActionButton: liste.isEmpty
          ? null
          : FloatingActionButton.extended(
              icon: const Icon(Icons.replay_rounded),
              label: const Text('Tekrar çöz'),
              onPressed: () {
                final secim = (liste.toList()..shuffle()).take(10).toList();
                Navigator.push(context, MaterialPageRoute(builder: (_) => TestCoz(secim)))
                    .then((_) => setState(() {}));
              },
            ),
      body: liste.isEmpty
          ? const Center(child: Text('Henüz yanlışın yok 🎉', style: TextStyle(fontSize: 18)))
          : ListView(padding: const EdgeInsets.fromLTRB(12, 12, 12, 90), children: [
              for (var i = 0; i < liste.length; i++)
                _SoruKarti(
                  liste[i],
                  no: i + 1,
                  ek: IconButton(
                    tooltip: 'Öğrendim, sil',
                    icon: const Icon(Icons.check_circle_rounded, color: Renk.yesil),
                    onPressed: () async {
                      await Depo.yanlisSil(liste[i]);
                      setState(() {});
                    },
                  ),
                ),
            ]),
    );
  }
}
