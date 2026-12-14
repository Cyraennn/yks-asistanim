import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart';

import 'ekranlar/asistan_ekrani.dart';
import 'ekranlar/giris_ekrani.dart';
import 'ekranlar/konu_ekrani.dart';
import 'ekranlar/pdf_ekrani.dart';
import 'ekranlar/sesli_ekran.dart';
import 'ekranlar/test_ekrani.dart';
import 'servisler/anahtar.dart';
import 'servisler/depo.dart';
import 'servisler/ses.dart';
import 'tema.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Depo.baslat();
  await Anahtar.yukle();
  await pdfrxFlutterInitialize();
  runApp(const Uygulama());
}

class Uygulama extends StatelessWidget {
  const Uygulama({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'YKS Asistanım',
        debugShowCheckedModeBanner: false,
        theme: tema(),
        // Giriş yoksa (ya da anahtar geçersiz olunca) giriş ekranı gösterilir.
        home: ValueListenableBuilder<bool>(
          valueListenable: Anahtar.girisli,
          builder: (context, girisli, _) =>
              girisli ? const AnaSayfa() : GirisEkrani(girisYapildi: () {}),
        ),
      );
}

class AnaSayfa extends StatefulWidget {
  const AnaSayfa({super.key});
  @override
  State<AnaSayfa> createState() => _AnaSayfaState();
}

class _AnaSayfaState extends State<AnaSayfa> {
  int _sekme = 0;
  int _testAcilis = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _sekme, children: [
        const AsistanEkrani(),
        const KonuEkrani(),
        // Her açılışta istatistik tazelensin.
        TestKurulum(key: ValueKey(_testAcilis), sekme: true),
        const PdfEkrani(),
        // Sesli ekran sadece açıkken var olsun; çıkınca mikrofon ve ses kapanır.
        _sekme == 4 ? const SesliEkran() : const SizedBox(),
      ]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _sekme,
        backgroundColor: Colors.white,
        indicatorColor: Renk.balon,
        onDestinationSelected: (i) {
          Ses.dur();
          setState(() {
            if (i == 2 && _sekme != 2) _testAcilis++;
            _sekme = i;
          });
        },
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.chat_bubble_outline_rounded),
              selectedIcon: Icon(Icons.chat_bubble_rounded),
              label: 'Asistan'),
          NavigationDestination(
              icon: Icon(Icons.menu_book_outlined), selectedIcon: Icon(Icons.menu_book_rounded), label: 'Konular'),
          NavigationDestination(icon: Icon(Icons.quiz_outlined), selectedIcon: Icon(Icons.quiz_rounded), label: 'Test'),
          NavigationDestination(
              icon: Icon(Icons.picture_as_pdf_outlined),
              selectedIcon: Icon(Icons.picture_as_pdf_rounded),
              label: 'PDF'),
          NavigationDestination(icon: Icon(Icons.mic_none_rounded), selectedIcon: Icon(Icons.mic_rounded), label: 'Sesli'),
        ],
      ),
    );
  }
}
