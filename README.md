# YKS Asistanım — Exam Prep Assistant

<p><img src="docs/yks1.png" width="230" alt="Test setup"> <img src="docs/yks2.png" width="230" alt="Question"></p>
<sub>UI mockup · arayüz çizimi</sub>

Study assistant for Turkey's university entrance exam (YKS: TYT/AYT).

**Tabs**
- **Asistan** – ask by text or photo
- **Konular** – topic explanations for TYT/AYT subjects
- **Test** – AI-generated ÖSYM-style 5-option questions, net score (4 wrong = −1 correct) and a mistakes list
- **PDF** – load a PDF and ask questions about it
- **Sesli** – voice tutor (speech-to-text + TTS)

**Run**
```bash
flutter pub get
flutter run --dart-define=OPENROUTER_API_KEY=sk-or-...
flutter test
```
Release APK (Windows): `tool/apk_derle.ps1` → `dist/`. Uygulamaya API anahtarı gömülmez; kullanıcılar ilk açılışta kendi ücretsiz OpenRouter hesabıyla giriş yapar (OAuth PKCE) ya da anahtarlarını elle girer.

🇹🇷 TYT/AYT hazırlığı için soru asistanı, konu anlatımı, net hesaplı test, PDF ve sesli öğretmen.
