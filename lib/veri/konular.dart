/// YKS dersleri ve konu başlıkları (TYT + AYT, özet liste).
class Ders {
  final String ad;
  final String simge;
  final List<String> tyt;
  final List<String> ayt;
  const Ders(this.ad, this.simge, this.tyt, this.ayt);
}

const dersler = <Ders>[
  Ders('Matematik', '➗', [
    'Temel Kavramlar', 'Sayı Basamakları', 'Bölme ve Bölünebilme', 'EBOB - EKOK',
    'Rasyonel Sayılar', 'Basit Eşitsizlikler', 'Mutlak Değer', 'Üslü Sayılar',
    'Köklü Sayılar', 'Çarpanlara Ayırma', 'Oran - Orantı', 'Denklem Çözme',
    'Sayı Problemleri', 'Kesir Problemleri', 'Yaş Problemleri', 'Yüzde - Kâr - Zarar',
    'Karışım Problemleri', 'Hareket Problemleri', 'İşçi Problemleri', 'Kümeler',
    'Mantık', 'Fonksiyonlar', 'Polinomlar', 'Permütasyon - Kombinasyon', 'Olasılık',
    'Veri - İstatistik',
  ], [
    'İkinci Dereceden Denklemler', 'Karmaşık Sayılar', 'Parabol', 'Eşitsizlikler',
    'Logaritma', 'Diziler', 'Trigonometri', 'Limit ve Süreklilik', 'Türev',
    'Türevin Uygulamaları', 'İntegral', 'Binom', 'Fonksiyonlarda Uygulamalar',
  ]),
  Ders('Geometri', '📐', [
    'Doğruda ve Üçgende Açılar', 'Dik Üçgen ve Pisagor', 'İkizkenar ve Eşkenar Üçgen',
    'Üçgende Alan', 'Açıortay ve Kenarortay', 'Üçgende Benzerlik', 'Çokgenler',
    'Dörtgenler', 'Yamuk', 'Paralelkenar', 'Çember ve Daire', 'Katı Cisimler',
  ], [
    'Analitik Geometri: Nokta ve Doğru', 'Dönüşüm Geometrisi', 'Çemberin Analitiği',
    'Katı Cisimler (Prizma, Silindir, Koni, Küre)', 'Trigonometrik Uygulamalar',
  ]),
  Ders('Fizik', '⚛️', [
    'Fizik Bilimine Giriş', 'Madde ve Özellikleri', 'Hareket ve Kuvvet', 'Enerji',
    'Isı ve Sıcaklık', 'Elektrostatik', 'Elektrik Akımı', 'Manyetizma', 'Basınç',
    'Kaldırma Kuvveti', 'Dalgalar', 'Optik',
  ], [
    'Vektörler', 'Bağıl Hareket', 'Newton Yasaları', 'Atışlar', 'İş, Güç, Enerji',
    'İtme ve Momentum', 'Tork ve Denge', 'Basit Makineler', 'Elektriksel Alan ve Potansiyel',
    'Manyetik Alan ve İndüksiyon', 'Alternatif Akım', 'Çembersel Hareket',
    'Basit Harmonik Hareket', 'Dalga Mekaniği', 'Atom Fiziği ve Modern Fizik',
  ]),
  Ders('Kimya', '🧪', [
    'Kimya Bilimi', 'Atom ve Periyodik Sistem', 'Kimyasal Türler Arası Etkileşimler',
    'Maddenin Halleri', 'Doğa ve Kimya', 'Kimyanın Temel Kanunları', 'Mol Kavramı',
    'Kimyasal Tepkimeler', 'Karışımlar', 'Asitler, Bazlar ve Tuzlar', 'Kimya Her Yerde',
  ], [
    'Modern Atom Teorisi', 'Gazlar', 'Sıvı Çözeltiler', 'Kimyasal Tepkimelerde Enerji',
    'Tepkime Hızı', 'Kimyasal Denge', 'Asit-Baz Dengesi', 'Çözünürlük Dengesi',
    'Elektrokimya', 'Karbon Kimyasına Giriş', 'Organik Bileşikler',
  ]),
  Ders('Biyoloji', '🧬', [
    'Canlıların Ortak Özellikleri', 'Canlıların Temel Bileşenleri', 'Hücre',
    'Canlıların Sınıflandırılması', 'Hücre Bölünmeleri', 'Kalıtım', 'Ekosistem Ekolojisi',
  ], [
    'Sinir Sistemi', 'Endokrin Sistem', 'Duyu Organları', 'Destek ve Hareket Sistemi',
    'Sindirim Sistemi', 'Dolaşım Sistemi', 'Solunum Sistemi', 'Boşaltım Sistemi',
    'Üreme Sistemi', 'Komünite ve Popülasyon Ekolojisi', 'Genden Proteine',
    'Canlılarda Enerji Dönüşümleri', 'Bitki Biyolojisi',
  ]),
  Ders('Türkçe', '📖', [
    'Sözcükte Anlam', 'Cümlede Anlam', 'Paragraf', 'Ses Bilgisi', 'Yazım Kuralları',
    'Noktalama İşaretleri', 'Sözcük Türleri', 'Fiiller ve Fiilimsi', 'Cümlenin Ögeleri',
    'Cümle Türleri', 'Anlatım Bozuklukları',
  ], []),
  Ders('Edebiyat', '🖋️', [], [
    'Şiir Bilgisi', 'Söz Sanatları', 'İslamiyet Öncesi Türk Edebiyatı', 'Divan Edebiyatı',
    'Halk Edebiyatı', 'Tanzimat Edebiyatı', 'Servet-i Fünun', 'Milli Edebiyat',
    'Cumhuriyet Dönemi Edebiyatı', 'Edebi Akımlar', 'Roman, Hikâye, Tiyatro',
  ]),
  Ders('Tarih', '🏛️', [
    'Tarih Bilimine Giriş', 'İlk Çağ Uygarlıkları', 'İlk Türk Devletleri',
    'İslam Tarihi ve Türk-İslam Devletleri', 'Osmanlı Kuruluş ve Yükselme',
    'Osmanlı Duraklama ve Gerileme', 'Kurtuluş Savaşı', 'Atatürk İlke ve İnkılapları',
  ], [
    'Osmanlı Kültür ve Medeniyeti', 'XX. Yüzyıl Başlarında Dünya', 'II. Dünya Savaşı',
    'Soğuk Savaş Dönemi', 'Küreselleşen Dünya', 'Türk Dış Politikası',
  ]),
  Ders('Coğrafya', '🌍', [
    'Doğa ve İnsan', 'Harita Bilgisi', 'İklim Bilgisi', 'Yer Şekilleri', 'Nüfus',
    'Göç ve Yerleşme', 'Türkiye\'nin Coğrafi Özellikleri', 'Doğal Afetler',
  ], [
    'Ekosistemler', 'Ekonomik Faaliyetler', 'Türkiye Ekonomisi', 'Bölgeler ve Ülkeler',
    'Küresel Ortam', 'Çevre ve Toplum',
  ]),
  Ders('Felsefe', '💭', [
    'Felsefeye Giriş', 'Bilgi Felsefesi', 'Varlık Felsefesi', 'Ahlak Felsefesi',
    'Sanat Felsefesi', 'Din Felsefesi', 'Siyaset Felsefesi', 'Bilim Felsefesi',
  ], [
    'Mantık', 'Psikoloji', 'Sosyoloji', 'Felsefe Tarihi',
  ]),
  Ders('Din Kültürü', '🕌', [
    'Bilgi ve İnanç', 'Din ve İslam', 'İslam ve İbadet', 'Ahlak ve Değerler',
    'Hz. Muhammed', 'Din ve Kültür', 'İslam Düşüncesinde Yorumlar',
  ], []),
  Ders('İngilizce', '🇬🇧', [], [
    'Vocabulary', 'Grammar', 'Cloze Test', 'Sentence Completion', 'Translation',
    'Reading Comprehension', 'Dialogue Completion', 'Paragraph Completion', 'Irrelevant Sentence',
  ]),
];

/// Asistan sekmesindeki ders seçici: tüm dersler + Koç.
final dersAdlari = [...dersler.map((d) => d.ad), 'Koç'];
