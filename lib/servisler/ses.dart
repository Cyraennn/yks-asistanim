import 'package:flutter_tts/flutter_tts.dart';

/// Uygulama genelinde tek seslendirici (Türkçe).
class Ses {
  static final tts = FlutterTts();
  static bool _hazir = false;

  static Future<void> _baslat() async {
    if (_hazir) return;
    await tts.setLanguage('tr-TR');
    await tts.setSpeechRate(0.5);
    await tts.awaitSpeakCompletion(true);
    _hazir = true;
  }

  /// Metni okur; okuma bitince döner.
  static Future<void> oku(String metin) async {
    await _baslat();
    await tts.stop();
    await tts.speak(temizle(metin));
  }

  static Future<void> dur() => tts.stop();

  /// Markdown ve LaTeX işaretlerini okunabilir hale getirir.
  static String temizle(String m) {
    var t = m
        .replaceAll(RegExp(r'\\[\(\)\[\]]'), ' ')
        .replaceAllMapped(RegExp(r'\\frac\{([^}]*)\}\{([^}]*)\}'), (x) => '${x[1]} bölü ${x[2]}')
        .replaceAllMapped(RegExp(r'\\sqrt\{([^}]*)\}'), (x) => 'karekök ${x[1]}')
        .replaceAll(r'\cdot', ' çarpı ')
        .replaceAll(r'\times', ' çarpı ')
        .replaceAll('^2', ' kare')
        .replaceAll('^3', ' küp')
        .replaceAll('^', ' üssü ')
        .replaceAll(RegExp(r'\\[a-zA-Z]+'), ' ')
        .replaceAll(RegExp(r'[#*_`>|{}$]'), ' ')
        .replaceAll(RegExp(r'^\s*[-•]\s+', multiLine: true), '')
        .replaceAll(RegExp(r'[ \t]+'), ' ');
    return t.trim();
  }
}
