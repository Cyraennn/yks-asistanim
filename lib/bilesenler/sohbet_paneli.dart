import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gpt_markdown/gpt_markdown.dart';
import 'package:image_picker/image_picker.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../servisler/ai.dart';
import '../servisler/ses.dart';
import '../tema.dart';

class _Satir {
  final Mesaj mesaj;
  final bool gizli; // AI'a gider ama ekranda görünmez
  final bool hata; // ekranda görünür ama AI'a gitmez
  const _Satir(this.mesaj, {this.gizli = false, this.hata = false});
}

/// Asistan, Konular ve PDF sekmelerinin ortak sohbet ekranı.
class SohbetPaneli extends StatefulWidget {
  final String Function() sistem;

  /// Açılışta otomatik gönderilen, ekranda görünmeyen ilk istek.
  final Mesaj? ilkIstek;

  /// Giriş kutusunun üstünde duran hazır istek düğmeleri.
  final List<String> hizli;
  final bool fotograf;
  final String ipucu;
  final Widget? bos;

  const SohbetPaneli({
    super.key,
    required this.sistem,
    this.ilkIstek,
    this.hizli = const [],
    this.fotograf = true,
    this.ipucu = 'Sorunu yaz...',
    this.bos,
  });

  @override
  State<SohbetPaneli> createState() => SohbetPaneliState();
}

class SohbetPaneliState extends State<SohbetPaneli> {
  final _satirlar = <_Satir>[];
  final _yazi = TextEditingController();
  final _kaydir = ScrollController();
  final _stt = SpeechToText();
  final _ai = AiServisi();
  bool _bekliyor = false;
  bool _dinliyor = false;
  String? _resim;

  @override
  void initState() {
    super.initState();
    final ilk = widget.ilkIstek;
    if (ilk != null) WidgetsBinding.instance.addPostFrameCallback((_) => gonder(ilk, gizli: true));
  }

  @override
  void dispose() {
    _stt.stop();
    Ses.dur();
    _yazi.dispose();
    _kaydir.dispose();
    super.dispose();
  }

  /// Dışarıdan da çağrılabilir (ör. PDF ekranındaki hazır düğmeler).
  Future<void> gonder(Mesaj mesaj, {bool gizli = false}) async {
    if (_bekliyor) return;
    setState(() {
      _satirlar.add(_Satir(mesaj, gizli: gizli));
      _bekliyor = true;
    });
    _asagi();
    try {
      final gecmis = [for (final s in _satirlar) if (!s.hata) s.mesaj];
      final cevap = await _ai.sor(widget.sistem(), gecmis);
      if (!mounted) return;
      setState(() => _satirlar.add(_Satir(Mesaj('assistant', cevap))));
    } on AiHatasi catch (e) {
      if (!mounted) return;
      setState(() => _satirlar.add(_Satir(Mesaj('assistant', '⚠️ ${e.mesaj}'), hata: true)));
    } finally {
      if (mounted) setState(() => _bekliyor = false);
      _asagi();
    }
  }

  void _yaziyiGonder([String? hazir]) {
    final metin = (hazir ?? _yazi.text).trim();
    if (metin.isEmpty && _resim == null) return;
    final resim = _resim;
    _yazi.clear();
    setState(() => _resim = null);
    gonder(Mesaj('user', metin, resimler: [?resim]));
  }

  void _asagi() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_kaydir.hasClients) {
          _kaydir.animateTo(_kaydir.position.maxScrollExtent + 200,
              duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
        }
      });

  Future<void> _fotografSec() async {
    final kaynak = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (c) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
              leading: const Icon(Icons.photo_camera_rounded),
              title: const Text('Fotoğraf çek'),
              onTap: () => Navigator.pop(c, ImageSource.camera)),
          ListTile(
              leading: const Icon(Icons.photo_library_rounded),
              title: const Text('Galeriden seç'),
              onTap: () => Navigator.pop(c, ImageSource.gallery)),
        ]),
      ),
    );
    if (kaynak == null) return;
    final dosya = await ImagePicker().pickImage(source: kaynak);
    if (dosya == null) return;
    final b64 = await AiServisi.resimHazirla(await dosya.readAsBytes());
    if (mounted) setState(() => _resim = b64);
  }

  Future<void> _dikte() async {
    if (_dinliyor) {
      await _stt.stop();
      setState(() => _dinliyor = false);
      return;
    }
    final hazir = await _stt.initialize(onStatus: (s) {
      if ((s == 'done' || s == 'notListening') && mounted) setState(() => _dinliyor = false);
    });
    if (!hazir) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Mikrofon kullanılamıyor.')));
      }
      return;
    }
    setState(() => _dinliyor = true);
    await _stt.listen(
      listenOptions: SpeechListenOptions(partialResults: true, localeId: 'tr_TR'),
      onResult: (r) => setState(() => _yazi.text = r.recognizedWords),
    );
  }

  @override
  Widget build(BuildContext context) {
    final gorunen = _satirlar.where((s) => !s.gizli).toList();
    return Column(children: [
      Expanded(
        child: gorunen.isEmpty && !_bekliyor
            ? Center(child: widget.bos ?? const SizedBox())
            : ListView.builder(
                controller: _kaydir,
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
                itemCount: gorunen.length + (_bekliyor ? 1 : 0),
                itemBuilder: (_, i) =>
                    i == gorunen.length ? const _Yaziyor() : CevapBalonu(gorunen[i].mesaj),
              ),
      ),
      if (widget.hizli.isNotEmpty)
        SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            children: [
              for (final h in widget.hizli)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 4),
                  child: ActionChip(
                    label: Text(h),
                    onPressed: _bekliyor ? null : () => _yaziyiGonder(h),
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: Color(0xFFF9A8D4)),
                  ),
                ),
            ],
          ),
        ),
      if (_resim != null)
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
          child: Row(children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.memory(base64Decode(_resim!), height: 64, width: 64, fit: BoxFit.cover),
            ),
            const SizedBox(width: 8),
            const Expanded(child: Text('Fotoğraf eklendi', style: TextStyle(color: Renk.soluk))),
            IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => setState(() => _resim = null)),
          ]),
        ),
      SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
          child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            if (widget.fotograf)
              IconButton(
                icon: const Icon(Icons.add_a_photo_rounded, color: Renk.koyuPembe),
                onPressed: _bekliyor ? null : _fotografSec,
              ),
            Expanded(
              child: TextField(
                controller: _yazi,
                minLines: 1,
                maxLines: 5,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  hintText: _dinliyor ? 'Dinliyorum...' : widget.ipucu,
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(22), borderSide: BorderSide.none),
                  suffixIcon: IconButton(
                    icon: Icon(_dinliyor ? Icons.mic_rounded : Icons.mic_none_rounded,
                        color: _dinliyor ? Renk.kirmizi : Renk.soluk),
                    onPressed: _dikte,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),
            IconButton.filled(
              icon: const Icon(Icons.send_rounded),
              onPressed: _bekliyor ? null : () => _yaziyiGonder(),
            ),
          ]),
        ),
      ),
    ]);
  }
}

/// Tek mesaj balonu: öğrenci sağda, öğretmen solda (Markdown + formül).
class CevapBalonu extends StatelessWidget {
  final Mesaj mesaj;
  const CevapBalonu(this.mesaj, {super.key});

  @override
  Widget build(BuildContext context) {
    final ben = mesaj.rol == 'user';
    final genislik = MediaQuery.sizeOf(context).width * (ben ? 0.8 : 0.92);
    return Align(
      alignment: ben ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(maxWidth: genislik),
        margin: const EdgeInsets.symmetric(vertical: 5),
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
        decoration: BoxDecoration(
          color: ben ? Renk.pembe : Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(ben ? 18 : 4),
            bottomRight: Radius.circular(ben ? 4 : 18),
          ),
          boxShadow: Renk.golge(),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final r in mesaj.resimler)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.memory(base64Decode(r), height: 160, fit: BoxFit.cover),
              ),
            ),
          if (ben)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(mesaj.metin, style: const TextStyle(color: Colors.white, fontSize: 15.5)),
            )
          else ...[
            GptMarkdown(mesaj.metin, style: const TextStyle(color: Renk.yazi, fontSize: 15.5, height: 1.4)),
            Row(mainAxisAlignment: MainAxisAlignment.end, children: [
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: 'Sesli oku',
                icon: const Icon(Icons.volume_up_rounded, size: 20, color: Renk.soluk),
                onPressed: () => Ses.oku(mesaj.metin),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: 'Kopyala',
                icon: const Icon(Icons.copy_rounded, size: 18, color: Renk.soluk),
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: mesaj.metin));
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Kopyalandı')));
                },
              ),
            ]),
          ],
        ]),
      ),
    );
  }
}

class _Yaziyor extends StatelessWidget {
  const _Yaziyor();
  @override
  Widget build(BuildContext context) => const Align(
        alignment: Alignment.centerLeft,
        child: Padding(
          padding: EdgeInsets.all(10),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Avatar(boyut: 28),
            SizedBox(width: 10),
            SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2.4)),
            SizedBox(width: 10),
            Text('Düşünüyorum...', style: TextStyle(color: Renk.soluk)),
          ]),
        ),
      );
}
