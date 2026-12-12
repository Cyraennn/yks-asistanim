import 'dart:math';

import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../servisler/ai.dart';
import '../servisler/depo.dart';
import '../servisler/ses.dart';
import '../talimatlar.dart';
import '../tema.dart';
import '../veri/konular.dart';

enum _Durum { bosta, dinliyor, dusunuyor, konusuyor }

/// Sesli öğretmen: küreye dokun, konuş; cevabı sesli okur ve tekrar dinler.
class SesliEkran extends StatefulWidget {
  const SesliEkran({super.key});
  @override
  State<SesliEkran> createState() => _SesliEkranState();
}

class _SesliEkranState extends State<SesliEkran> with SingleTickerProviderStateMixin {
  final _stt = SpeechToText();
  final _ai = AiServisi();
  final _gecmis = <Mesaj>[];
  late final _nabiz = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat();
  _Durum _durum = _Durum.bosta;
  bool _sttHazir = false;
  bool _islendi = false;
  String _duyulan = '';
  String _cevap = '';
  String _ders = Depo.metin('ders', 'Matematik');

  bool get _aktif => _durum != _Durum.bosta;

  @override
  void dispose() {
    _durum = _Durum.bosta;
    _stt.cancel();
    Ses.dur();
    _nabiz.dispose();
    super.dispose();
  }

  Future<void> _dokun() async {
    if (_aktif) {
      setState(() => _durum = _Durum.bosta);
      await _stt.cancel();
      await Ses.dur();
      return;
    }
    await _dinle();
  }

  Future<void> _dinle() async {
    if (!_sttHazir) {
      _sttHazir = await _stt.initialize(onStatus: _sttDurumu, onError: (_) => _sttDurumu('done'));
      if (!_sttHazir) {
        _goster('Mikrofon kullanılamıyor. İzin verdiğinden emin ol.');
        return;
      }
    }
    if (!mounted) return;
    setState(() {
      _durum = _Durum.dinliyor;
      _duyulan = '';
      _islendi = false;
    });
    await _stt.listen(
      listenOptions: SpeechListenOptions(
        partialResults: true,
        localeId: 'tr_TR',
        pauseFor: const Duration(seconds: 3),
        listenFor: const Duration(seconds: 60),
      ),
      onResult: (r) {
        setState(() => _duyulan = r.recognizedWords);
        if (r.finalResult) _isle();
      },
    );
  }

  /// Dinleme bitti ama son sonuç gelmediyse (sessizlik) elimizdekini işle.
  void _sttDurumu(String s) {
    if ((s == 'done' || s == 'notListening') && _durum == _Durum.dinliyor) {
      Future.delayed(const Duration(milliseconds: 400), () {
        if (_durum == _Durum.dinliyor && !_islendi) _isle();
      });
    }
  }

  Future<void> _isle() async {
    if (_islendi) return;
    _islendi = true;
    final soz = _duyulan.trim();
    if (soz.isEmpty) {
      setState(() => _durum = _Durum.bosta);
      _goster('Seni duyamadım, küreye dokunup tekrar dene.');
      return;
    }
    setState(() => _durum = _Durum.dusunuyor);
    _gecmis.add(Mesaj('user', soz));
    try {
      final sistem = '${Talimat.sesli}\nŞu anki ders: $_ders.';
      final son = _gecmis.length > 12 ? _gecmis.sublist(_gecmis.length - 12) : _gecmis;
      final cevap = await _ai.sor(sistem, son);
      if (!mounted || _durum == _Durum.bosta) return;
      _gecmis.add(Mesaj('assistant', cevap));
      setState(() {
        _cevap = cevap;
        _durum = _Durum.konusuyor;
      });
      await Ses.oku(cevap);
      if (mounted && _durum == _Durum.konusuyor) await _dinle();
    } on AiHatasi catch (e) {
      _gecmis.removeLast();
      if (!mounted) return;
      setState(() => _durum = _Durum.bosta);
      _goster(e.mesaj);
    }
  }

  void _goster(String m) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  }

  @override
  Widget build(BuildContext context) {
    final etiket = switch (_durum) {
      _Durum.bosta => 'Konuşmak için küreye dokun',
      _Durum.dinliyor => 'Dinliyorum...',
      _Durum.dusunuyor => 'Düşünüyorum...',
      _Durum.konusuyor => 'Anlatıyorum... (durdurmak için dokun)',
    };
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sesli Öğretmen', style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          IconButton(
            tooltip: 'Sohbeti sıfırla',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => setState(() {
              _gecmis.clear();
              _cevap = '';
              _duyulan = '';
            }),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(children: [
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
                        label: Text(d), selected: d == _ders, onSelected: (_) => setState(() => _ders = d)),
                  ),
              ],
            ),
          ),
          const Spacer(),
          GestureDetector(
            onTap: _dokun,
            child: AnimatedBuilder(
              animation: _nabiz,
              builder: (_, _) => _Kure(_durum, _nabiz.value),
            ),
          ),
          const SizedBox(height: 22),
          Text(etiket, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Renk.koyuPembe)),
          const Spacer(),
          Container(
            constraints: const BoxConstraints(maxHeight: 220),
            margin: const EdgeInsets.all(14),
            padding: const EdgeInsets.all(14),
            width: double.infinity,
            decoration: BoxDecoration(
                color: Colors.white, borderRadius: BorderRadius.circular(18), boxShadow: Renk.golge()),
            child: SingleChildScrollView(
              reverse: true,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (_duyulan.isNotEmpty)
                  Text('Sen: $_duyulan', style: const TextStyle(color: Renk.soluk, fontStyle: FontStyle.italic)),
                if (_cevap.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(_cevap, style: const TextStyle(color: Renk.yazi, fontSize: 15.5, height: 1.4)),
                ],
                if (_duyulan.isEmpty && _cevap.isEmpty)
                  const Text(
                    'Örnek: "Türevi bana sıfırdan anlatır mısın?" ya da "Paragraf sorularında nasıl hızlanırım?"',
                    style: TextStyle(color: Renk.soluk),
                  ),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}

class _Kure extends StatelessWidget {
  final _Durum durum;
  final double t;
  const _Kure(this.durum, this.t);

  @override
  Widget build(BuildContext context) {
    final dalga = sin(t * 2 * pi);
    final olcek = switch (durum) {
      _Durum.bosta => 1 + 0.02 * dalga,
      _Durum.dinliyor => 1 + 0.08 * dalga,
      _Durum.dusunuyor => 1 + 0.03 * sin(t * 6 * pi),
      _Durum.konusuyor => 1 + 0.06 * sin(t * 4 * pi).abs(),
    };
    final ikon = switch (durum) {
      _Durum.bosta => Icons.mic_none_rounded,
      _Durum.dinliyor => Icons.mic_rounded,
      _Durum.dusunuyor => Icons.more_horiz_rounded,
      _Durum.konusuyor => Icons.graphic_eq_rounded,
    };
    return Transform.scale(
      scale: olcek,
      child: Container(
        width: 200,
        height: 200,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const RadialGradient(colors: [Color(0xFFFBCFE8), Color(0xFFEC4899), Color(0xFFBE185D)]),
          boxShadow: [
            BoxShadow(
              color: Renk.pembe.withValues(alpha: durum == _Durum.bosta ? 0.25 : 0.5),
              blurRadius: 40 + 20 * dalga.abs(),
              spreadRadius: durum == _Durum.dinliyor ? 8 : 2,
            ),
          ],
        ),
        child: Icon(ikon, color: Colors.white, size: 72),
      ),
    );
  }
}
