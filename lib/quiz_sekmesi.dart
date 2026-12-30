import 'reklam_servisi.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'web_shim_io.dart' if (dart.library.js_interop) 'package:web/web.dart' as web;
import 'translations_and_logo.dart';
import 'quiz_soru_havuzu.dart';
import 'quiz_ceviri_de_fr.dart';
import 'ilim_yolculugu_oyun.dart';

// ============================================================================
// GÜNLÜK İSLAMİ QUİZ MODELİ VE SORU HAVUZU
// ============================================================================

class QuizSoruModel {
  final int id;
  final String kategoriTr;
  final String kategoriEn;
  final String kategoriAr;
  final String soruTr;
  final String soruEn;
  final String soruAr;
  final List<String> seceneklerTr;
  final List<String> seceneklerEn;
  final List<String> seceneklerAr;
  final int dogruIndex; // 0, 1, 2, 3
  final String aciklamaTr;
  final String aciklamaEn;
  final List<int> secenekSirasi;

  const QuizSoruModel({
    required this.id,
    required this.kategoriTr,
    required this.kategoriEn,
    required this.kategoriAr,
    required this.soruTr,
    required this.soruEn,
    required this.soruAr,
    required this.seceneklerTr,
    required this.seceneklerEn,
    required this.seceneklerAr,
    required this.dogruIndex,
    required this.aciklamaTr,
    required this.aciklamaEn,
    this.secenekSirasi = const [0, 1, 2, 3],
  });

  String soru(String dil) {
    if (dil == 'DE' && kQuizCeviriDe.containsKey(id)) return kQuizCeviriDe[id]!.soru;
    if (dil == 'FR' && kQuizCeviriFr.containsKey(id)) return kQuizCeviriFr[id]!.soru;
    if (dil == 'EN') return soruEn;
    if (dil == 'AR') return soruAr;
    return soruTr;
  }

  String kategori(String dil) {
    if (dil == 'DE' && kQuizCeviriDe.containsKey(id)) return kQuizCeviriDe[id]!.kategori;
    if (dil == 'FR' && kQuizCeviriFr.containsKey(id)) return kQuizCeviriFr[id]!.kategori;
    if (dil == 'EN') return kategoriEn;
    if (dil == 'AR') return kategoriAr;
    return kategoriTr;
  }

  List<String> secenekler(String dil) {
    if (dil == 'DE' && kQuizCeviriDe.containsKey(id)) {
      final ham = kQuizCeviriDe[id]!.secenekler;
      return secenekSirasi.map((i) => ham[i.clamp(0, ham.length - 1)]).toList();
    }
    if (dil == 'FR' && kQuizCeviriFr.containsKey(id)) {
      final ham = kQuizCeviriFr[id]!.secenekler;
      return secenekSirasi.map((i) => ham[i.clamp(0, ham.length - 1)]).toList();
    }
    if (dil == 'EN') return seceneklerEn;
    if (dil == 'AR') return seceneklerAr;
    return seceneklerTr;
  }

  String aciklama(String dil) {
    if (dil == 'DE' && kQuizCeviriDe.containsKey(id)) return kQuizCeviriDe[id]!.aciklama;
    if (dil == 'FR' && kQuizCeviriFr.containsKey(id)) return kQuizCeviriFr[id]!.aciklama;
    if (dil == 'EN') return aciklamaEn;
    return aciklamaTr;
  }

  /// Şıkları (A, B, C, D) ve doğru cevabı rastgele karıştırılmış (shuffled) yeni bir QuizSoruModel döndürür.
  QuizSoruModel karistir({int? seed}) {
    final List<int> siraliIndeksler = [0, 1, 2, 3];
    final rng = seed != null ? math.Random(seed) : math.Random();
    siraliIndeksler.shuffle(rng);

    final yeniSecTr = siraliIndeksler.map((i) => seceneklerTr[i]).toList();
    final yeniSecEn = siraliIndeksler.map((i) => seceneklerEn[i]).toList();
    final yeniSecAr = siraliIndeksler.map((i) => seceneklerAr[i]).toList();
    final yeniSira = siraliIndeksler.map((i) => secenekSirasi[i]).toList();
    final yeniDogru = siraliIndeksler.indexOf(dogruIndex);

    return QuizSoruModel(
      id: id,
      kategoriTr: kategoriTr,
      kategoriEn: kategoriEn,
      kategoriAr: kategoriAr,
      soruTr: soruTr,
      soruEn: soruEn,
      soruAr: soruAr,
      seceneklerTr: yeniSecTr,
      seceneklerEn: yeniSecEn,
      seceneklerAr: yeniSecAr,
      dogruIndex: yeniDogru,
      aciklamaTr: aciklamaTr,
      aciklamaEn: aciklamaEn,
      secenekSirasi: yeniSira,
    );
  }
}

/// Zengin İslami Soru Havuzu (Siyer, Kur'an-ı Kerim, Fıkıh, Akâid, Sahabe, Ahlak)
const List<QuizSoruModel> kIslamiSoruHavuzu = [
  QuizSoruModel(
    id: 1,
    kategoriTr: "Kur'an-ı Kerim",
    kategoriEn: "Holy Quran",
    kategoriAr: "القرآن الكريم",
    soruTr: "Kur'an-ı Kerim'in 'Kur'an'ın Kalbi' olarak nitelendirilen suresi hangisidir?",
    soruEn: "Which surah is known as the 'Heart of the Quran'?",
    soruAr: "أي سورة تُعرف بـ 'قلب القرآن'؟",
    seceneklerTr: ["Yâsîn Suresi", "Fâtiha Suresi", "İhlâs Suresi", "Rahmân Suresi"],
    seceneklerEn: ["Surah Ya-Sin", "Surah Al-Fatihah", "Surah Al-Ikhlas", "Surah Ar-Rahman"],
    seceneklerAr: ["سورة يس", "سورة الفاتحة", "سورة الإخلاص", "سورة الرحمن"],
    dogruIndex: 0,
    aciklamaTr: "Peygamber Efendimiz (s.a.v.) 'Her şeyin bir kalbi vardır; Kur'an'ın kalbi de Yâsîn'dir' buyurmuştur (Tirmizî, Sevâbü'l-Kur'an, 7).",
    aciklamaEn: "The Prophet (pbuh) said: 'Everything has a heart, and the heart of the Quran is Ya-Sin' (Tirmidhi).",
  ),
  QuizSoruModel(
    id: 2,
    kategoriTr: "Siyer & Peygamberimiz",
    kategoriEn: "Prophetic Seerah",
    kategoriAr: "السيرة النبوية",
    soruTr: "Peygamberimiz Hz. Muhammed'e (s.a.v.) inen ilk ayetler hangi surede yer almaktadır?",
    soruEn: "In which surah were the first verses revealed to Prophet Muhammad (pbuh)?",
    soruAr: "في أي سورة نزلت أول آيات على النبي محمد صلى الله عليه وسلم؟",
    seceneklerTr: ["Alak Suresi", "Müddessir Suresi", "Fâtiha Suresi", "Kadir Suresi"],
    seceneklerEn: ["Surah Al-Alaq", "Surah Al-Muddathir", "Surah Al-Fatihah", "Surah Al-Qadr"],
    seceneklerAr: ["سورة العلق", "سورة المدثر", "سورة الفاتحة", "سورة القدر"],
    dogruIndex: 0,
    aciklamaTr: "Hira Mağarası'nda Cebrail (a.s.) vasıtasıyla inen ilk vahiy Alak Suresi'nin ilk beş ayetidir: 'Yaratan Rabbinin adıyla oku!'",
    aciklamaEn: "The first revelation in Cave Hira was the first 5 verses of Surah Al-Alaq: 'Read in the name of your Lord who created.'",
  ),
  QuizSoruModel(
    id: 3,
    kategoriTr: "İbadet & Fıkıh",
    kategoriEn: "Worship & Fiqh",
    kategoriAr: "العبادات والفقه",
    soruTr: "İslam'ın beş şartından biri olan zekât, nisap miktarı mala sahip olanlara senede kaç kez farzdır?",
    soruEn: "Zakat, one of the five pillars of Islam, is obligatory how many times per year for eligible wealth?",
    soruAr: "الزكاة، أحد أركان الإسلام الخمسة، كم مرة تجب في العام؟",
    seceneklerTr: ["Yılda 1 kez", "Her ay 1 kez", "Yılda 2 kez", "İki yılda 1 kez"],
    seceneklerEn: ["Once a year", "Once a month", "Twice a year", "Once every two years"],
    seceneklerAr: ["مرة واحدة في السنة", "مرة كل شهر", "مرتان في السنة", "مرة كل سنتين"],
    dogruIndex: 0,
    aciklamaTr: "Zekât, nisap miktarı malın üzerinden bir kamerî yıl (354 gün) geçtikten sonra yılda bir defa verilir.",
    aciklamaEn: "Zakat becomes due once per lunar year after wealth has been held above the nisab threshold for a full year.",
  ),
  QuizSoruModel(
    id: 4,
    kategoriTr: "Sahabe-i Kiram",
    kategoriEn: "Companions (Sahabah)",
    kategoriAr: "الصحابة الكرام",
    soruTr: "Hicret gecesi Peygamberimiz'in (s.a.v.) yatağına yatarak canını feda etmeye hazır olan sahabi kimdir?",
    soruEn: "Which companion risked his life by sleeping in the Prophet's bed during the night of Hijrah?",
    soruAr: "من الصحابي الذي بات في فراش النبي ليلة الهجرة فداءً له؟",
    seceneklerTr: ["Hz. Ali (r.a.)", "Hz. Ebubekir (r.a.)", "Hz. Ömer (r.a.)", "Hz. Osman (r.a.)"],
    seceneklerEn: ["Ali ibn Abi Talib (ra)", "Abu Bakr As-Siddiq (ra)", "Umar ibn Al-Khattab (ra)", "Uthman ibn Affan (ra)"],
    seceneklerAr: ["علي بن أبي طالب رضي الله عنه", "أبو بكر الصديق رضي الله عنه", "عمر بن الخطاب رضي الله عنه", "عثمان بن عفان رضي الله عنه"],
    dogruIndex: 0,
    aciklamaTr: "Hz. Ali (r.a.), müşriklerin suikast planına rağmen Hz. Peygamber'in yatağına yatarak emanetleri sahiplerine teslim etme görevini üstlenmiştir.",
    aciklamaEn: "Ali (ra) willingly slept in the Prophet's bed during the Migration night and later safely returned all trusts to their owners.",
  ),
  QuizSoruModel(
    id: 5,
    kategoriTr: "Kur'an-ı Kerim",
    kategoriEn: "Holy Quran",
    kategoriAr: "القرآن الكريم",
    soruTr: "Kur'an-ı Kerim'in en uzun suresi hangisidir?",
    soruEn: "Which is the longest surah in the Holy Quran?",
    soruAr: "ما هي أطول سورة في القرآن الكريم؟",
    seceneklerTr: ["Bakara Suresi (286 Ayet)", "Âl-i İmrân Suresi", "Nisâ Suresi", "A'râf Suresi"],
    seceneklerEn: ["Surah Al-Baqarah (286 Verses)", "Surah Ali 'Imran", "Surah An-Nisa", "Surah Al-A'raf"],
    seceneklerAr: ["سورة البقرة (٢٨٦ آية)", "سورة آل عمران", "سورة النساء", "سورة الأعراف"],
    dogruIndex: 0,
    aciklamaTr: "Bakara Suresi 286 ayetiyle Kur'an-ı Kerim'in en uzun suresidir ve içinde Âyetü'l-Kürsî yer alır.",
    aciklamaEn: "Surah Al-Baqarah, with 286 verses, is the longest chapter in the Quran and contains Ayat al-Kursi.",
  ),
  QuizSoruModel(
    id: 6,
    kategoriTr: "Akâid & İman",
    kategoriEn: "Aqeedah & Faith",
    kategoriAr: "العقيدة والإيمان",
    soruTr: "Dört büyük melekten biri olan ve tabiat olaylarını idare etmekle görevli melek hangisidir?",
    soruEn: "Which of the four archangels is tasked with managing natural events and provision?",
    soruAr: "أي من الملائكة الأربعة الكبار موكل بالرياح والأمطار والأرزاق؟",
    seceneklerTr: ["Mikâil (a.s.)", "Cebrail (a.s.)", "İsrafil (a.s.)", "Azrail (a.s.)"],
    seceneklerEn: ["Mikaeel (Michael)", "Jibreel (Gabriel)", "Israfeel (Raphael)", "Izraeel (Azrael)"],
    seceneklerAr: ["ميكائيل عليه السلام", "جبريل عليه السلام", "إسرافيل عليه السلام", "عزرائيل عليه السلام"],
    dogruIndex: 0,
    aciklamaTr: "Mikâil (a.s.), Allah'ın izniyle yağmur, rüzgâr ve rızık gibi tabiat olaylarını düzenlemekle görevlidir.",
    aciklamaEn: "Angel Mikaeel is commissioned with natural phenomena such as rain, vegetation, and provisions.",
  ),
  QuizSoruModel(
    id: 7,
    kategoriTr: "Siyer & Peygamberimiz",
    kategoriEn: "Prophetic Seerah",
    kategoriAr: "السيرة النبوية",
    soruTr: "Peygamber Efendimiz'in (s.a.v.) Medine'ye hicretinden sonra devesi Kasvâ'nın çöktüğü arsada inşa edilen mescid hangisidir?",
    soruEn: "Which mosque was built on the land where the Prophet's camel Qaswa knelt in Madinah?",
    soruAr: "أي مسجد بُني في المكان الذي بركت فيه ناقة النبي القصواء بالمدينة؟",
    seceneklerTr: ["Mescid-i Nebevî", "Kuba Mescidi", "Mescid-i Kıbleteyn", "Mescid-i Cum'a"],
    seceneklerEn: ["Al-Masjid an-Nabawi", "Quba Mosque", "Masjid al-Qiblatayn", "Jumu'ah Mosque"],
    seceneklerAr: ["المسجد النبوي الشريف", "مسجد قباء", "مسجد القبلتين", "مسجد الجمعة"],
    dogruIndex: 0,
    aciklamaTr: "Mescid-i Nebevî, iki yetim çocuğa ait olan ve bedeli ödenerek satın alınan arsa üzerine Peygamberimiz ve ashabı tarafından bizzat inşa edilmiştir.",
    aciklamaEn: "Al-Masjid an-Nabawi was constructed by the Prophet (pbuh) and his companions upon reaching central Madinah.",
  ),
  QuizSoruModel(
    id: 8,
    kategoriTr: "Kur'an-ı Kerim",
    kategoriEn: "Holy Quran",
    kategoriAr: "القرآن الكريم",
    soruTr: "Kur'an-ı Kerim'de başında Besmele bulunmayan tek sure hangisidir?",
    soruEn: "Which is the only surah in the Quran that does not begin with Bismillah?",
    soruAr: "ما هي السورة الوحيدة في القرآن التي لا تبدأ بالبسملة؟",
    seceneklerTr: ["Tevbe Suresi", "Enfâl Suresi", "Yûnus Suresi", "Hûd Suresi"],
    seceneklerEn: ["Surah At-Tawbah", "Surah Al-Anfal", "Surah Yunus", "Surah Hud"],
    seceneklerAr: ["سورة التوبة", "سورة الأنفال", "سورة يونس", "سورة هود"],
    dogruIndex: 0,
    aciklamaTr: "Tevbe Suresi müşriklere ültimatom ve savaş ilanıyla başladığı için rahmet ve emân ifadesi olan Besmele ile başlamaz.",
    aciklamaEn: "Surah At-Tawbah begins without Bismillah as it declared severe disavowal and ultimatum towards treaty-breakers.",
  ),
  QuizSoruModel(
    id: 9,
    kategoriTr: "İbadet & Fıkıh",
    kategoriEn: "Worship & Fiqh",
    kategoriAr: "العبادات والفقه",
    soruTr: "Cuma namazının farzı kaç rekâttır?",
    soruEn: "How many rak'ahs is the obligatory (fard) part of Friday prayer?",
    soruAr: "كم عدد ركعات فرض صلاة الجمعة؟",
    seceneklerTr: ["2 Rekât", "4 Rekât", "3 Rekât", "1 Rekât"],
    seceneklerEn: ["2 Rak'ahs", "4 Rak'ahs", "3 Rak'ahs", "1 Rak'ah"],
    seceneklerAr: ["ركعتان", "أربع ركعات", "ثلاث ركعات", "ركعة واحدة"],
    dogruIndex: 0,
    aciklamaTr: "Cuma namazının farzı cemaatle ve imam arkasında kılınan 2 rekâttır; öncesinde hutbe dinlenir.",
    aciklamaEn: "The obligatory (fard) portion of Friday prayer is 2 rak'ahs prayed in congregation following the Khutbah.",
  ),
  QuizSoruModel(
    id: 10,
    kategoriTr: "Peygamberler Tarihi",
    kategoriEn: "Stories of Prophets",
    kategoriAr: "قصص الأنبياء",
    soruTr: "Kur'an'da 'Halîlullah' (Allah'ın Dostu) olarak anılan peygamber kimdir?",
    soruEn: "Which prophet is given the title 'Khaleelullah' (Friend of Allah) in the Quran?",
    soruAr: "من هو النبي الملقب بـ 'خليل الله' في القرآن الكريم؟",
    seceneklerTr: ["Hz. İbrahim (a.s.)", "Hz. Musa (a.s.)", "Hz. İsa (a.s.)", "Hz. Nuh (a.s.)"],
    seceneklerEn: ["Prophet Ibrahim (Abraham)", "Prophet Musa (Moses)", "Prophet Isa (Jesus)", "Prophet Nuh (Noah)"],
    seceneklerAr: ["إبراهيم عليه السلام", "موسى عليه السلام", "عيسى عليه السلام", "نوح عليه السلام"],
    dogruIndex: 0,
    aciklamaTr: "Nisâ Suresi 125. ayette: 'Allah İbrahim'i dost (halîl) edinmiştir' buyrulmaktadır.",
    aciklamaEn: "The Quran states in An-Nisa 125: 'And Allah took Ibrahim as an intimate friend.'",
  ),
  QuizSoruModel(
    id: 11,
    kategoriTr: "Kur'an-ı Kerim",
    kategoriEn: "Holy Quran",
    kategoriAr: "القرآن الكريم",
    soruTr: "Kur'an-ı Kerim'in 'Ümmü'l-Kitâb' (Kitabın Anası) olarak bilinen ilk suresi hangisidir?",
    soruEn: "Which surah is known as 'Umm al-Kitab' (Mother of the Book)?",
    soruAr: "أي سورة تُعرف بـ 'أم الكتاب'؟",
    seceneklerTr: ["Fâtiha Suresi", "Bakara Suresi", "İhlâs Suresi", "Âl-i İmrân Suresi"],
    seceneklerEn: ["Surah Al-Fatihah", "Surah Al-Baqarah", "Surah Al-Ikhlas", "Surah Ali 'Imran"],
    seceneklerAr: ["سورة الفاتحة", "سورة البقرة", "سورة الإخلاص", "سورة آل عمران"],
    dogruIndex: 0,
    aciklamaTr: "Fâtiha Suresi Kur'an'ın özünü ve tüm manasını ihtiva ettiği için 'Ümmü'l-Kitâb' ve 'Seb'ul-Mesânî' unvanlarıyla anılır.",
    aciklamaEn: "Surah Al-Fatihah embodies the essence of the Quran and is titled Umm al-Kitab.",
  ),
  QuizSoruModel(
    id: 12,
    kategoriTr: "Siyer & Peygamberimiz",
    kategoriEn: "Prophetic Seerah",
    kategoriAr: "السيرة النبوية",
    soruTr: "Peygamber Efendimiz (s.a.v.) Veda Haccı'nı hicretin kaçıncı yılında ifa etmiştir?",
    soruEn: "In which year of the Hijrah did Prophet Muhammad (pbuh) perform the Farewell Pilgrimage?",
    soruAr: "في أي سنة هجرية أدى النبي صلى الله عليه وسلم حجة الوداع؟",
    seceneklerTr: ["Hicretin 10. Yılı", "Hicretin 8. Yılı", "Hicretin 9. Yılı", "Hicretin 11. Yılı"],
    seceneklerEn: ["10th Year AH", "8th Year AH", "9th Year AH", "11th Year AH"],
    seceneklerAr: ["السنة العاشرة للهجرة", "السنة الثامنة للهجرة", "السنة التاسعة للهجرة", "السنة الحادية عشرة"],
    dogruIndex: 0,
    aciklamaTr: "Peygamberimiz (s.a.v.) Hicretin 10. yılında 100 bini aşkın ashabıyla Veda Haccı'nı gerçekleştirmiş ve Veda Hutbesi'ni irad etmiştir.",
    aciklamaEn: "The Farewell Pilgrimage took place in the 10th year of the Islamic calendar with over 100,000 companions.",
  ),
  QuizSoruModel(
    id: 13,
    kategoriTr: "Ahlak & Hadis",
    kategoriEn: "Ethics & Hadith",
    kategoriAr: "الأخلاق والحديث",
    soruTr: "'Müslüman, elinden ve dilinden diğer Müslümanların emin olduğu kimsedir' hadisi hangi temel esere aittir?",
    soruEn: "'A true Muslim is the one from whose tongue and hand others are safe.' In which works is this recorded?",
    soruAr: "'المسلم من سلم المسلمون من لسانه ويده'. في أي الصحاح ورد هذا الحديث؟",
    seceneklerTr: ["Sahih-i Buhârî & Müslim", "Sünen-i Dârimî", "Muvatta", "Müsned-i Zeyd"],
    seceneklerEn: ["Sahih al-Bukhari & Muslim", "Sunan ad-Darimi", "Muwatta Imam Malik", "Musnad of Zayd"],
    seceneklerAr: ["صحيح البخاري ومسلم", "سنن الدارمي", "موطأ الإمام مالك", "مسند زيد"],
    dogruIndex: 0,
    aciklamaTr: "Bu sahih hadis-i şerif İslam ahlakının temel taşlarından biridir ve müttefekun aleyhtir (Buhârî, İman, 4; Müslim, İman, 64).",
    aciklamaEn: "Agreed upon by Bukhari and Muslim, this is a cornerstone teaching on Islamic ethics and social harmony.",
  ),
  QuizSoruModel(
    id: 14,
    kategoriTr: "İbadet & Fıkıh",
    kategoriEn: "Worship & Fiqh",
    kategoriAr: "العبادات والفقه",
    soruTr: "Oruç tutmaya niyetlenen kişinin imsak vaktinden önce yediği berekete vesile olan yemeğe ne ad verilir?",
    soruEn: "What is the pre-dawn meal eaten by fasting believers before Fajr called?",
    soruAr: "ما اسم الوجبة المباركة التي يتناولها الصائم قبل طلوع الفجر؟",
    seceneklerTr: ["Sahur", "İftar", "Kuşluk", "Teheccüd"],
    seceneklerEn: ["Suhur", "Iftar", "Duha", "Tahajjud"],
    seceneklerAr: ["السحور", "الإفطار", "الضحى", "التهجد"],
    dogruIndex: 0,
    aciklamaTr: "Peygamberimiz 'Sahura kalkın, zira sahurda bereket vardır' buyurmuştur (Buhârî, Savm, 20).",
    aciklamaEn: "The Prophet (pbuh) said: 'Take the Suhur meal, for indeed there is blessing in Suhur' (Bukhari).",
  ),
  QuizSoruModel(
    id: 15,
    kategoriTr: "Kur'an-ı Kerim",
    kategoriEn: "Holy Quran",
    kategoriAr: "القرآن الكريم",
    soruTr: "Kur'an-ı Kerim'de kaç cüz ve kaç sure bulunmaktadır?",
    soruEn: "How many Juz (parts) and Surahs (chapters) are in the Holy Quran?",
    soruAr: "كم جزءاً وكم سورة في القرآن الكريم؟",
    seceneklerTr: ["30 Cüz - 114 Sure", "30 Cüz - 110 Sure", "28 Cüz - 114 Sure", "30 Cüz - 112 Sure"],
    seceneklerEn: ["30 Juz - 114 Surahs", "30 Juz - 110 Surahs", "28 Juz - 114 Surahs", "30 Juz - 112 Surahs"],
    seceneklerAr: ["٣٠ جزءاً - ١١٤ سورة", "٣٠ جزءاً - ١١٠ سور", "٢٨ جزءاً - ١١٤ سورة", "٣٠ جزءاً - ١١٢ سورة"],
    dogruIndex: 0,
    aciklamaTr: "Kur'an-ı Kerim 30 eşit cüzden ve 114 sureden teşekkül etmektedir; toplam 6236 ayettir.",
    aciklamaEn: "The Quran contains 30 parts (juz) and 114 chapters (surahs) totaling 6,236 verses.",
  ),
  QuizSoruModel(
    id: 16,
    kategoriTr: "Peygamberler Tarihi",
    kategoriEn: "Stories of Prophets",
    kategoriAr: "قصص الأنبياء",
    soruTr: "Büyük tufanda gemi inşa ederek inananları ve hayvan çiftlerini kurtaran ulu'l-azm peygamber kimdir?",
    soruEn: "Which resolute prophet built the Ark by divine command to save believers from the great deluge?",
    soruAr: "من هو النبي من أولي العزم الذي بنى السفينة بأمر الله لإنقاذ المؤمنين من الطوفان؟",
    seceneklerTr: ["Hz. Nuh (a.s.)", "Hz. Hud (a.s.)", "Hz. Salih (a.s.)", "Hz. Lut (a.s.)"],
    seceneklerEn: ["Prophet Nuh (Noah)", "Prophet Hud", "Prophet Salih", "Prophet Lut (Lot)"],
    seceneklerAr: ["نوح عليه السلام", "هود عليه السلام", "صالح عليه السلام", "لوط عليه السلام"],
    dogruIndex: 0,
    aciklamaTr: "Hz. Nuh (a.s.), kavmini 950 yıl tevhide davet etmiş ve ilahi emirle tufan gemisini inşa etmiştir.",
    aciklamaEn: "Prophet Nuh (as) called his people to monotheism for nearly a millennium and constructed the Ark.",
  ),
  QuizSoruModel(
    id: 17,
    kategoriTr: "İbadet & Fıkıh",
    kategoriEn: "Worship & Fiqh",
    kategoriAr: "العبادات والفقه",
    soruTr: "Günde beş vakit namaz hicret öncesi hangi mübarek gecede farz kılınmıştır?",
    soruEn: "On which blessed night before the Hijrah were the five daily prayers made obligatory?",
    soruAr: "في أي ليلة مباركة فُرضت الصلوات الخمس قبل الهجرة؟",
    seceneklerTr: ["İsrâ ve Mi'râc Gecesi", "Kadir Gecesi", "Berat Gecesi", "Mevlid Kandili"],
    seceneklerEn: ["The Night of Isra and Mi'raj", "Laylat al-Qadr", "Laylat al-Bara'at", "Mawlid an-Nabi"],
    seceneklerAr: ["ليلة الإسراء والمعراج", "ليلة القدر", "ليلة النصف من شعبان", "المولد النبوي"],
    dogruIndex: 0,
    aciklamaTr: "Beş vakit namaz, Peygamberimiz'in semaya yükseldiği Mi'râc hadisesinde vasıtasız olarak farz kılınmıştır.",
    aciklamaEn: "The five daily prayers were ordained directly by Allah during the miraculous Ascension (Mi'raj).",
  ),
  QuizSoruModel(
    id: 18,
    kategoriTr: "Kur'an-ı Kerim",
    kategoriEn: "Holy Quran",
    kategoriAr: "القرآن الكريم",
    soruTr: "Tevhid inancını en veciz ve berrak şekilde açıklayan 'De ki: O Allah tektir' ayetiyle başlayan sure hangisidir?",
    soruEn: "Which surah defines pure monotheism, starting with 'Say, He is Allah, [who is] One'?",
    soruAr: "أي سورة توضح عقيدة التوحيد الصافية وتبدأ بـ 'قُلْ هُوَ اللَّهُ أَحَدٌ'؟",
    seceneklerTr: ["İhlâs Suresi", "Felak Suresi", "Nâs Suresi", "Kâfirûn Suresi"],
    seceneklerEn: ["Surah Al-Ikhlas", "Surah Al-Falaq", "Surah An-Nas", "Surah Al-Kafirun"],
    seceneklerAr: ["سورة الإخلاص", "سورة الفلق", "سورة الناس", "سورة الكافرون"],
    dogruIndex: 0,
    aciklamaTr: "İhlâs Suresi Kur'an'ın üçte birine denk fazilete sahip olup tevhidin en berrak ifadesidir.",
    aciklamaEn: "Surah Al-Ikhlas is considered equivalent to one-third of the Quran in virtue and core theological meaning.",
  ),
  QuizSoruModel(
    id: 19,
    kategoriTr: "Siyer & Peygamberimiz",
    kategoriEn: "Prophetic Seerah",
    kategoriAr: "السيرة النبوية",
    soruTr: "Peygamberimiz'in (s.a.v.) Medine'ye teşriflerinde ilk ev sahipliği yapan ve kabri İstanbul Eyüpsultan'da bulunan büyük sahabi kimdir?",
    soruEn: "Which revered companion hosted the Prophet upon arriving in Madinah, whose tomb is in Istanbul?",
    soruAr: "من هو الصحابي الجليل الذي استضاف النبي في المدينة وقبره اليوم في إسطنبول؟",
    seceneklerTr: ["Ebu Eyyûb el-Ensârî (r.a.)", "Sa'd b. Muaz (r.a.)", "Enes b. Malik (r.a.)", "Mus'ab b. Umeyr (r.a.)"],
    seceneklerEn: ["Abu Ayyub al-Ansari (ra)", "Sa'd ibn Mu'adh (ra)", "Anas ibn Malik (ra)", "Mus'ab ibn 'Umayr (ra)"],
    seceneklerAr: ["أبو أيوب الأنصاري رضي الله عنه", "سعد بن معاذ رضي الله عنه", "أنس بن مالك رضي الله عنه", "مصعب بن عمير رضي الله عنه"],
    dogruIndex: 0,
    aciklamaTr: "Halid b. Zeyd Ebu Eyyûb el-Ensârî (r.a.), Mescid-i Nebevî yapılana kadar Peygamberimiz'i 7 ay evinde ağırlamıştır.",
    aciklamaEn: "Abu Ayyub al-Ansari hosted the Prophet (pbuh) for seven months until his home adjacent to the mosque was ready.",
  ),
  QuizSoruModel(
    id: 20,
    kategoriTr: "Akâid & İman",
    kategoriEn: "Aqeedah & Faith",
    kategoriAr: "العقيدة والإيمان",
    soruTr: "İmanın altı şartından biri olan 'Kadere İman' neyi ifade eder?",
    soruEn: "What does belief in 'Qadar' (Divine Decree), the 6th pillar of Iman, entail?",
    soruAr: "ماذا يعني الإيمان بالقدر، الركن السادس من أركان الإيمان؟",
    seceneklerTr: [
      "Hayır ve şerrin Allah'ın ilmi, iradesi ve takdiriyle olduğuna inanmak",
      "Sadece peygamberlere inanmak",
      "Sadece ölümden sonraki hayata inanmak",
      "Yalnızca meleklere inanmak"
    ],
    seceneklerEn: [
      "Belief that all good and decree unfold with Allah's knowledge and will",
      "Belief only in Prophets",
      "Belief only in the Hereafter",
      "Belief only in Angels"
    ],
    seceneklerAr: [
      "الإيمان بأن كل خير وشر يجري بعلم الله وإرادته ومشيئته",
      "الإيمان بالأنبياء فقط",
      "الإيمان باليوم الآخر فقط",
      "الإيمان بالملائكة فقط"
    ],
    dogruIndex: 0,
    aciklamaTr: "Kadere iman; kâinatta meydana gelen her şeyin Allah'ın ezeli ilmi, iradesi ve yaratması ile gerçekleştiğini tasdik etmektir.",
    aciklamaEn: "Belief in divine decree means submitting that everything in the cosmos occurs according to God's eternal knowledge and creative will.",
  ),
];

// ============================================================================
// GÜNLÜK 5 SORUYU BELİRLEYEN VE DEVAMLI TUTAN SERVİS
// ============================================================================

class GunlukQuizServisi {
  static const String _storagePrefix = 'vakti_huzur_quiz_gun_';
  static const String solvedQuestionIdsKey = 'solved_question_ids';
  static SharedPreferences? _prefs;

  static Future<void> baslat() async {
    try {
      _prefs ??= await SharedPreferences.getInstance();
      await IlimYolculuguServisi.baslat();
      // Eğer SharedPreferences içinde solved_question_ids varsa localStorage önbelleğine de yansıt
      final spList = _prefs!.getStringList(solvedQuestionIdsKey);
      if (spList != null && spList.isNotEmpty) {
        final ids = spList.map((e) => int.tryParse(e)).whereType<int>().toList();
        web.window.localStorage.setItem(solvedQuestionIdsKey, jsonEncode(ids));
      }
    } catch (_) {}
  }

  static List<int> cozulenSoruIdleriniGetir() {
    final Set<int> idSet = {};
    try {
      final spList = _prefs?.getStringList(solvedQuestionIdsKey);
      if (spList != null) {
        for (final s in spList) {
          final v = int.tryParse(s);
          if (v != null) idSet.add(v);
        }
      }
    } catch (_) {}
    try {
      final raw = web.window.localStorage.getItem(solvedQuestionIdsKey) ??
          web.window.localStorage.getItem('vakti_huzur_cozulen_sorular_v2');
      if (raw != null && raw.isNotEmpty) {
        final list = (jsonDecode(raw) as List).map((e) => (e as num).toInt());
        idSet.addAll(list);
      }
    } catch (_) {}
    return idSet.toList();
  }

  static void cozulenSoruIdleriniKaydet(List<int> ids) {
    final temiz = ids.toSet().toList();
    try {
      _prefs?.setStringList(solvedQuestionIdsKey, temiz.map((e) => e.toString()).toList());
    } catch (_) {}
    try {
      web.window.localStorage.setItem(solvedQuestionIdsKey, jsonEncode(temiz));
    } catch (_) {}
  }

  static void cozulenSorulariSifirla() {
    try {
      _prefs?.remove(solvedQuestionIdsKey);
    } catch (_) {}
    try {
      web.window.localStorage.removeItem(solvedQuestionIdsKey);
      web.window.localStorage.removeItem('vakti_huzur_cozulen_sorular_v2');
    } catch (_) {}
  }

  static String bugunKodu() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  /// 100 soruluk havuzdan 20 gün boyunca KESİNLİKLE tekrarsız 5 soru seçer ve her sorunun A, B, C, D şıklarını karıştırır.
  /// 100 soru (20 gün) tamamlandığında `solved_question_ids` havuzu sıfırlanıp yeni 20 günlük döngü başlatılır.
  static List<QuizSoruModel> bugununSorulari({bool yeniPratikTur = false}) {
    final bugunTarihKodu = bugunKodu();
    final bugunCacheKey = 'vakti_huzur_quiz_sorular_$bugunTarihKodu';

    // Gün içinde tekrar girildiğinde aynı günün 5 sorusunu getir, ancak şıkları (A, B, C, D) her ekrana gelişte taze karıştır!
    if (!yeniPratikTur) {
      try {
        final rawCache = _prefs?.getString(bugunCacheKey) ??
            web.window.localStorage.getItem(bugunCacheKey);
        if (rawCache != null && rawCache.isNotEmpty) {
          final decodedList = jsonDecode(rawCache) as List<dynamic>;
          final List<QuizSoruModel> onbellekSorular = [];
          for (final item in decodedList) {
            final m = item as Map<String, dynamic>;
            final soruModel = QuizSoruModel(
              id: (m['id'] as num).toInt(),
              kategoriTr: m['kategoriTr'] ?? '',
              kategoriEn: m['kategoriEn'] ?? '',
              kategoriAr: m['kategoriAr'] ?? '',
              soruTr: m['soruTr'] ?? '',
              soruEn: m['soruEn'] ?? '',
              soruAr: m['soruAr'] ?? '',
              seceneklerTr: (m['seceneklerTr'] as List).cast<String>(),
              seceneklerEn: (m['seceneklerEn'] as List).cast<String>(),
              seceneklerAr: (m['seceneklerAr'] as List).cast<String>(),
              dogruIndex: (m['dogruIndex'] as num).toInt(),
              aciklamaTr: m['aciklamaTr'] ?? '',
              aciklamaEn: m['aciklamaEn'] ?? '',
              secenekSirasi: m['secenekSirasi'] != null
                  ? (m['secenekSirasi'] as List).map((e) => (e as num).toInt()).toList()
                  : const [0, 1, 2, 3],
            );
            // Her ekrana gelirken A, B, C, D şıklarının yerini (shuffle) karıştır
            onbellekSorular.add(soruModel.karistir());
          }
          if (onbellekSorular.length == 5) return onbellekSorular;
        }
      } catch (_) {}
    }

    // 100 soruluk özgün havuzu al
    final tumHavuz = List<QuizSoruModel>.from(kYuzlukIslamiSoruHavuzu);

    // Çözülmüş soru ID'lerini SharedPreferences ('solved_question_ids') üzerinden oku
    List<int> cozulenler = cozulenSoruIdleriniGetir();

    // 100 sorunun tamamı (20 gün x 5 soru) bittiyse havuzu sıfırla
    if (cozulenler.length >= tumHavuz.length || (tumHavuz.length - cozulenler.length) < 5) {
      cozulenler.clear();
      cozulenSorulariSifirla();
    }

    // Daha önce çözülmemiş soruları filtrele ve rastgele karıştır
    final cozulecekAdaylar = tumHavuz.where((s) => !cozulenler.contains(s.id)).toList();
    cozulecekAdaylar.shuffle(math.Random());

    // 5 yeni soru seç ve her birinin A, B, C, D şıklarını rastgele karıştır (shuffle)
    final List<QuizSoruModel> secilenler = [];
    for (int i = 0; i < 5 && i < cozulecekAdaylar.length; i++) {
      final hamSoru = cozulecekAdaylar[i];
      final karisikSoru = hamSoru.karistir();
      secilenler.add(karisikSoru);
      cozulenler.add(hamSoru.id);
    }

    // Güncel solved_question_ids listesini SharedPreferences içine kaydet
    cozulenSoruIdleriniKaydet(cozulenler);

    try {
      final serbestJson = jsonEncode(secilenler
          .map((s) => {
                'id': s.id,
                'kategoriTr': s.kategoriTr,
                'kategoriEn': s.kategoriEn,
                'kategoriAr': s.kategoriAr,
                'soruTr': s.soruTr,
                'soruEn': s.soruEn,
                'soruAr': s.soruAr,
                'seceneklerTr': s.seceneklerTr,
                'seceneklerEn': s.seceneklerEn,
                'seceneklerAr': s.seceneklerAr,
                'dogruIndex': s.dogruIndex,
                'aciklamaTr': s.aciklamaTr,
                'aciklamaEn': s.aciklamaEn,
                'secenekSirasi': s.secenekSirasi,
              })
          .toList());
      _prefs?.setString(bugunCacheKey, serbestJson);
      web.window.localStorage.setItem(bugunCacheKey, serbestJson);
    } catch (_) {}

    return secilenler;
  }

  /// Bugünün quiz tamamlanma durumunu okur
  static Map<String, dynamic>? bugununDurumunuYukle() {
    final key = '$_storagePrefix${bugunKodu()}';
    try {
      final raw = _prefs?.getString(key) ?? web.window.localStorage.getItem(key);
      if (raw != null && raw.isNotEmpty) {
        return jsonDecode(raw) as Map<String, dynamic>;
      }
    } catch (_) {}
    return null;
  }

  /// Bugünün quiz skorunu kalıcı kaydeder
  static void bugununDurumunuKaydet({
    required int dogruSayisi,
    required List<int?> secilenCevaplar,
  }) {
    final key = '$_storagePrefix${bugunKodu()}';
    try {
      final veri = jsonEncode({
        'tamamlandi': true,
        'skor': dogruSayisi,
        'tarih': bugunKodu(),
        'cevaplar': secilenCevaplar,
      });
      _prefs?.setString(key, veri);
      web.window.localStorage.setItem(key, veri);
    } catch (_) {}
  }
}

// ============================================================================
// QUİZ EKRANI (WIDGET)
// ============================================================================

class GunlukIslamiQuizSekmesi extends StatefulWidget {
  final ModernTema tema;
  final String dil;
  final VoidCallback onMenuAc;

  const GunlukIslamiQuizSekmesi({
    super.key,
    required this.tema,
    required this.dil,
    required this.onMenuAc,
  });

  @override
  State<GunlukIslamiQuizSekmesi> createState() => _GunlukIslamiQuizSekmesiState();
}

class _GunlukIslamiQuizSekmesiState extends State<GunlukIslamiQuizSekmesi> {
  int _ustAltSekme = 0; // 0: Quiz, 1: Oyun
  late List<QuizSoruModel> _sorular;
  int _aktifSoruIndex = 0;
  final List<int?> _secilenCevaplar = [null, null, null, null, null];
  bool _cevapVerildi = false;
  bool _tamamlandi = false;
  int _skor = 0;
  Timer? _geceSayaci;
  Duration _kalanSure = Duration.zero;

  @override
  void initState() {
    super.initState();
    _sorulariYukle();
    _geceSayaciniBaslat();
  }

  @override
  void dispose() {
    _geceSayaci?.cancel();
    super.dispose();
  }

  void _geceSayaciniBaslat() {
    _kalanSureyiHesapla();
    _geceSayaci = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) _kalanSureyiHesapla();
    });
  }

  void _kalanSureyiHesapla() {
    final now = DateTime.now();
    final yarin = DateTime(now.year, now.month, now.day + 1);
    final fark = yarin.difference(now);
    setState(() => _kalanSure = fark);
  }

  void _sorulariYukle() {
    _sorular = GunlukQuizServisi.bugununSorulari();
    final kayitli = GunlukQuizServisi.bugununDurumunuYukle();
    if (kayitli != null && kayitli['tamamlandi'] == true) {
      _tamamlandi = true;
      _skor = kayitli['skor'] as int? ?? 0;
      final rawCevap = kayitli['cevaplar'] as List<dynamic>?;
      if (rawCevap != null) {
        for (int i = 0; i < rawCevap.length && i < 5; i++) {
          _secilenCevaplar[i] = rawCevap[i] as int?;
        }
      }
    }
  }

  void _sikSec(int secenekIndex) {
    if (_cevapVerildi || _tamamlandi) return;
    HapticFeedback.mediumImpact();
    setState(() {
      _secilenCevaplar[_aktifSoruIndex] = secenekIndex;
      _cevapVerildi = true;
      if (secenekIndex == _sorular[_aktifSoruIndex].dogruIndex) {
        _skor++;
      }
    });
  }

  void _sonrakiSoruyaGec() {
    HapticFeedback.selectionClick();
    if (_aktifSoruIndex + 1 < _sorular.length) {
      setState(() {
        _aktifSoruIndex++;
        _cevapVerildi = false;
      });
    } else {
      // 5 soru bitti!
      HapticFeedback.heavyImpact();
      GunlukQuizServisi.bugununDurumunuKaydet(
        dogruSayisi: _skor,
        secilenCevaplar: _secilenCevaplar,
      );
      setState(() {
        _tamamlandi = true;
      });
      // Günlük 5 soru tamamlandığında İslami / Aile Güvenlikli Geçiş Reklamı göster
      // ve kapanınca bir sonrakini önceden hazırla
      InterstitialReklamYoneticisi.goster(onKapatildi: () {
        InterstitialReklamYoneticisi.oncedenYukle();
      });
    }
  }

  void _pratikYenidenBaslat() {
    setState(() {
      _sorular = GunlukQuizServisi.bugununSorulari(yeniPratikTur: true);
      _tamamlandi = false;
      _aktifSoruIndex = 0;
      _cevapVerildi = false;
      _skor = 0;
      for (int i = 0; i < 5; i++) {
        _secilenCevaplar[i] = null;
      }
    });
  }

  String _formatKalanSure(Duration d) {
    final s = d.inHours.toString().padLeft(2, '0');
    final dkk = (d.inMinutes % 60).toString().padLeft(2, '0');
    final sn = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$s:$dkk:$sn';
  }

  @override
  Widget build(BuildContext context) {
    final tema = widget.tema;
    final dil = widget.dil;

    return Scaffold(
      backgroundColor: tema.arkaPlan,
      appBar: AppBar(
        backgroundColor: tema.karanlikMi ? tema.arkaPlan : const Color(0xFF0F3D2E),
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.menu_rounded, color: tema.vurguAltin),
          tooltip: 'Menü',
          onPressed: widget.onMenuAc,
        ),
        title: Row(
          children: [
            ModernIslamiLogo(
              boyut: 28,
              altinRenk: tema.vurguAltin,
              arkaPlanRenk: tema.arkaPlan,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _ustAltSekme == 0
                        ? Ceviri.sec(
                            dil,
                            tr: 'Günlük İslami Quiz',
                            en: 'Daily Islamic Quiz',
                            de: 'Tägliches Islam-Quiz',
                            fr: 'Quiz Islamique Quotidien',
                            ar: 'المسابقة الإسلامية اليومية',
                          )
                        : Ceviri.sec(
                            dil,
                            tr: 'İlim Oyunları & Yolculuk',
                            en: 'Islamic Games & Journey',
                            de: 'Islamische Spiele & Reise',
                            fr: 'Jeux Islamiques & Parcours',
                            ar: 'ألعاب المعرفة والرحلة',
                          ),
                    style: TextStyle(
                      fontFamily: 'Lora',
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: tema.yaziRengi,
                    ),
                  ),
                  Text(
                    _ustAltSekme == 0
                        ? Ceviri.sec(
                            dil,
                            tr: 'Her Gün Yeni 5 Soru ile İlim & Hikmet',
                            en: '5 Questions Every Day',
                            de: 'Jeden Tag 5 neue Fragen zu Wissen & Weisheit',
                            fr: '5 nouvelles questions chaque jour',
                            ar: '٥ أسئلة يومياً لزيادة المعرفة',
                          )
                        : Ceviri.sec(
                            dil,
                            tr: 'Günlük Seri, Rütbe Sistemi ve Mini Oyunlar',
                            en: 'Daily Streak, Rank System & Mini Games',
                            de: 'Tages-Serie, Ränge & Mini-Spiele',
                            fr: 'Série quotidienne, Rangs & Mini-Jeux',
                            ar: 'السلسلة اليومية والرتب والألعاب المصغرة',
                          ),
                    style: TextStyle(
                      fontSize: 11,
                      color: tema.vurguAltin.withValues(alpha: 0.9),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          // ÜST 2'Lİ GEÇİŞ: SOL "Quiz" | SAĞ "Oyun"
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: tema.kartRengi,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: tema.vurguAltin.withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => setState(() => _ustAltSekme = 0),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        decoration: BoxDecoration(
                          color: _ustAltSekme == 0 ? tema.vurguAltin : Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.quiz_rounded,
                              size: 16,
                              color: _ustAltSekme == 0 ? tema.arkaPlan : tema.ikincilYazi,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              Ceviri.sec(
                                dil,
                                tr: 'Quiz',
                                en: 'Quiz',
                                de: 'Quiz',
                                fr: 'Quiz',
                                ar: 'المسابقة',
                              ),
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: _ustAltSekme == 0 ? tema.arkaPlan : tema.yaziRengi,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => setState(() => _ustAltSekme = 1),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        decoration: BoxDecoration(
                          color: _ustAltSekme == 1 ? tema.vurguAltin : Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.sports_esports_rounded,
                              size: 16,
                              color: _ustAltSekme == 1 ? tema.arkaPlan : tema.ikincilYazi,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              Ceviri.sec(
                                dil,
                                tr: 'Oyun',
                                en: 'Games',
                                de: 'Spiel',
                                fr: 'Jeu',
                                ar: 'ألعاب',
                              ),
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: _ustAltSekme == 1 ? tema.arkaPlan : tema.yaziRengi,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: _ustAltSekme == 0
                ? (_tamamlandi ? _skorVeYarinEkrani(tema, dil) : _soruCozumEkrani(tema, dil))
                : OyunAlaniSekmesi(tema: tema, dil: dil),
          ),
        ],
      ),
    );
  }

  Widget _soruCozumEkrani(ModernTema tema, String dil) {
    final soru = _sorular[_aktifSoruIndex];
    final seciliSecenek = _secilenCevaplar[_aktifSoruIndex];
    final secenekler = soru.secenekler(dil);

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
        children: [
          // İlerleme Çubuğu ve Başlık
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: tema.kartRengi,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: tema.vurguAltin.withValues(alpha: 0.3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: tema.vurguAltin.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        soru.kategori(dil),
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.bold,
                          color: tema.vurguAltin,
                        ),
                      ),
                    ),
                    Text(
                      Ceviri.sec(
                        dil,
                        tr: 'Soru ${_aktifSoruIndex + 1} / 5',
                        en: 'Question ${_aktifSoruIndex + 1} / 5',
                        de: 'Frage ${_aktifSoruIndex + 1} / 5',
                        fr: 'Question ${_aktifSoruIndex + 1} / 5',
                        ar: 'السؤال ${_aktifSoruIndex + 1} من ٥',
                      ),
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                        color: tema.yaziRengi,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: (_aktifSoruIndex + 1) / 5.0,
                    minHeight: 7,
                    backgroundColor: tema.arkaPlan.withValues(alpha: 0.4),
                    valueColor: AlwaysStoppedAnimation<Color>(tema.vurguAltin),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Soru Kartı
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: tema.kartRengi,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: tema.vurguAltin.withValues(alpha: 0.4), width: 1.2),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.18),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.help_outline_rounded, color: tema.vurguAltin, size: 22),
                    const SizedBox(width: 8),
                    Text(
                      Ceviri.sec(
                        dil,
                        tr: 'Günün Sorusu',
                        en: 'Daily Question',
                        de: 'Frage des Tages',
                        fr: 'Question du Jour',
                        ar: 'سؤال اليوم',
                      ),
                      style: TextStyle(
                        color: tema.vurguAltin,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  soru.soru(dil),
                  style: TextStyle(
                    fontFamily: 'Lora',
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: tema.yaziRengi,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Şıklar (A, B, C, D)
          for (int i = 0; i < secenekler.length; i++) ...[
            _sikKarti(
              index: i,
              metin: secenekler[i],
              dogruIndex: soru.dogruIndex,
              seciliIndex: seciliSecenek,
              cevapVerildi: _cevapVerildi,
              tema: tema,
              onTap: () => _sikSec(i),
            ),
            const SizedBox(height: 10),
          ],

          // Açıklama ve Sonraki Butonu
          if (_cevapVerildi) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: (seciliSecenek == soru.dogruIndex
                        ? const Color(0xFF2ECC71)
                        : const Color(0xFFE74C3C))
                    .withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: (seciliSecenek == soru.dogruIndex
                          ? const Color(0xFF2ECC71)
                          : const Color(0xFFE74C3C))
                      .withValues(alpha: 0.5),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    seciliSecenek == soru.dogruIndex
                        ? Icons.check_circle_rounded
                        : Icons.info_outline_rounded,
                    color: seciliSecenek == soru.dogruIndex
                        ? const Color(0xFF2ECC71)
                        : const Color(0xFFE74C3C),
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          seciliSecenek == soru.dogruIndex
                              ? Ceviri.sec(
                                  dil,
                                  tr: 'Tebrikler, Doğru Cevap!',
                                  en: 'Correct!',
                                  de: 'Herzlichen Glückwunsch, richtige Antwort!',
                                  fr: 'Félicitations, bonne réponse !',
                                  ar: 'إجابة صحيحة!',
                                )
                              : Ceviri.sec(
                                  dil,
                                  tr: 'Doğru Cevap: ${secenekler[soru.dogruIndex]}',
                                  en: 'Correct Answer: ${secenekler[soru.dogruIndex]}',
                                  de: 'Richtige Antwort: ${secenekler[soru.dogruIndex]}',
                                  fr: 'Bonne réponse : ${secenekler[soru.dogruIndex]}',
                                  ar: 'إجابة غير صحيحة',
                                ),
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13.5,
                            color: seciliSecenek == soru.dogruIndex
                                ? const Color(0xFF2ECC71)
                                : const Color(0xFFE74C3C),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          soru.aciklama(dil),
                          style: TextStyle(
                            fontSize: 12,
                            color: tema.yaziRengi.withValues(alpha: 0.9),
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: tema.vurguAltin,
                foregroundColor: tema.arkaPlan,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              onPressed: _sonrakiSoruyaGec,
              icon: Icon(
                _aktifSoruIndex + 1 == 5 ? Icons.star_rounded : Icons.arrow_forward_rounded,
                size: 20,
              ),
              label: Text(
                _aktifSoruIndex + 1 == 5
                    ? Ceviri.sec(
                        dil,
                        tr: 'Günün Skorunu Gör',
                        en: 'View Today\'s Score',
                        de: 'Heutiges Ergebnis ansehen',
                        fr: 'Voir le score du jour',
                        ar: 'عرض نتيجة اليوم',
                      )
                    : Ceviri.sec(
                        dil,
                        tr: 'Sonraki Soruya Geç',
                        en: 'Next Question',
                        de: 'Nächste Frage',
                        fr: 'Question suivante',
                        ar: 'السؤال التالي',
                      ),
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _sikKarti({
    required int index,
    required String metin,
    required int dogruIndex,
    required int? seciliIndex,
    required bool cevapVerildi,
    required ModernTema tema,
    required VoidCallback onTap,
  }) {
    Color cerceveRenk = tema.vurguAltin.withValues(alpha: 0.25);
    Color arkaRenk = tema.kartRengi;
    Color yaziRenk = tema.yaziRengi;
    IconData? durumIkonu;

    if (cevapVerildi) {
      if (index == dogruIndex) {
        cerceveRenk = const Color(0xFF2ECC71);
        arkaRenk = const Color(0xFF2ECC71).withValues(alpha: 0.2);
        durumIkonu = Icons.check_circle_rounded;
      } else if (index == seciliIndex) {
        cerceveRenk = const Color(0xFFE74C3C);
        arkaRenk = const Color(0xFFE74C3C).withValues(alpha: 0.2);
        durumIkonu = Icons.cancel_rounded;
      }
    }

    final harfler = ['A', 'B', 'C', 'D'];

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: cevapVerildi ? null : onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: arkaRenk,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: cerceveRenk, width: cevapVerildi && (index == dogruIndex || index == seciliIndex) ? 1.8 : 1.0),
          ),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: tema.vurguAltin.withValues(alpha: 0.16),
                  border: Border.all(color: cerceveRenk),
                ),
                child: Text(
                  harfler[index],
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: tema.vurguAltin,
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  metin,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: yaziRenk,
                  ),
                ),
              ),
              if (durumIkonu != null) ...[
                const SizedBox(width: 8),
                Icon(
                  durumIkonu,
                  color: index == dogruIndex ? const Color(0xFF2ECC71) : const Color(0xFFE74C3C),
                  size: 22,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================================
  // GÜNÜN SKORU VE "YARIN YENİ 5 SORU İÇİN TEKRAR GEL" EKRANI
  // ============================================================================

  Widget _skorVeYarinEkrani(ModernTema tema, String dil) {
    String tebrikMesaji;
    if (_skor == 5) {
      tebrikMesaji = Ceviri.sec(
        dil,
        tr: '🌟 Mükemmel! 5\'te 5 Tam Puan! İlim ve maneviyatınız daim olsun.',
        en: '🌟 Perfect! 5 out of 5! May Allah increase your sacred knowledge.',
        de: '🌟 Perfekt! 5 von 5 Punkten! Möge Allah Ihr Wissen und Ihre Spiritualität mehren.',
        fr: '🌟 Parfait ! 5 sur 5 ! Qu’Allah accroisse votre savoir et votre spiritualité.',
        ar: '🌟 ممتاز! ٥ من ٥ كاملة! زادكم الله علماً ونوراً.',
      );
    } else if (_skor >= 3) {
      tebrikMesaji = Ceviri.sec(
        dil,
        tr: '🌿 Gayet Başarılı! 5 sorudan $_skor tanesini doğru bildiniz.',
        en: '🌿 Great result! You answered $_skor out of 5 correctly.',
        de: '🌿 Sehr gut! Sie haben $_skor von 5 Fragen richtig beantwortet.',
        fr: '🌿 Très beau résultat ! Vous avez répondu correctement à $_skor questions sur 5.',
        ar: '🌿 نتيجة ممتازة! أجبت على $_skor من ٥ أسئلة بشكل صحيح.',
      );
    } else {
      tebrikMesaji = Ceviri.sec(
        dil,
        tr: '📖 Güzel bir gayret! Öğrenilen her İslami hakikat bir nurdur.',
        en: '📖 A good effort! Every question is a seed of sacred wisdom.',
        de: '📖 Schöne Bemühung! Jede gelernte islamische Weisheit ist ein Licht.',
        fr: '📖 Bel effort ! Chaque vérité islamique apprise est une lumière.',
        ar: '📖 محاولة مباركة! كل معلومة دينية خطوة نحو النور.',
      );
    }

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 30),
        children: [
          // Ana Tebrik & Skor Kartı
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 26),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  tema.kartRengi,
                  tema.arkaPlan.withValues(alpha: 0.85),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: tema.vurguAltin, width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: tema.vurguAltin.withValues(alpha: 0.22),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              children: [
                Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: tema.vurguAltin.withValues(alpha: 0.2),
                    border: Border.all(color: tema.vurguAltin, width: 2),
                  ),
                  child: Icon(
                    _skor >= 3 ? Icons.emoji_events_rounded : Icons.workspace_premium_rounded,
                    color: tema.vurguAltin,
                    size: 42,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  Ceviri.sec(
                    dil,
                    tr: 'Günün Quizini Tamamladınız!',
                    en: 'Today\'s Quiz Completed!',
                    de: 'Heutiges Quiz abgeschlossen!',
                    fr: 'Quiz du jour terminé !',
                    ar: 'اكتملت مسابقة اليوم!',
                  ),
                  style: TextStyle(
                    fontFamily: 'Lora',
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: tema.yaziRengi,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  Ceviri.sec(
                    dil,
                    tr: 'Günün Skoru:',
                    en: 'Your Daily Score:',
                    de: 'Ihr heutiges Ergebnis:',
                    fr: 'Votre score du jour :',
                    ar: 'نتيجتك اليوم:',
                  ),
                  style: TextStyle(
                    color: tema.ikincilYazi,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$_skor / 5',
                  style: TextStyle(
                    fontFamily: 'Lora',
                    fontSize: 44,
                    fontWeight: FontWeight.w900,
                    color: tema.vurguAltin,
                    letterSpacing: 2.0,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  tebrikMesaji,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: tema.yaziRengi,
                    fontSize: 13,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // "YARIN YENİ 5 SORU İÇİN TEKRAR GEL" BANNERI VE GERİ SAYIM
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFF0F3D2E).withValues(alpha: 0.8),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: tema.vurguAltin.withValues(alpha: 0.45)),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.calendar_today_rounded, color: tema.vurguAltin, size: 20),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Text(
                        Ceviri.sec(
                          dil,
                          tr: 'Yarın Yeni 5 Soru İçin Tekrar Gel!',
                          en: 'Come Back Tomorrow for 5 New Questions!',
                          de: 'Kommen Sie morgen für 5 neue Fragen wieder!',
                          fr: 'Revenez demain pour 5 nouvelles questions !',
                          ar: 'عد غداً للحصول على ٥ أسئلة جديدة!',
                        ),
                        style: TextStyle(
                          fontFamily: 'Lora',
                          fontSize: 15.5,
                          fontWeight: FontWeight.bold,
                          color: tema.yaziRengi,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  Ceviri.sec(
                    dil,
                    tr: 'Her gece 00:00\'da yeni sorular eklenir. Kalan süre:',
                    en: 'New questions unlock every midnight. Time remaining:',
                    de: 'Jede Nacht um 00:00 Uhr werden neue Fragen freigeschaltet. Verbleibende Zeit:',
                    fr: 'De nouvelles questions chaque minuit. Temps restant :',
                    ar: 'تتجدد الأسئلة تلقائياً منتصف الليل. الوقت المتبقي:',
                  ),
                  style: TextStyle(fontSize: 12, color: tema.ikincilYazi),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  decoration: BoxDecoration(
                    color: tema.arkaPlan,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: tema.vurguAltin.withValues(alpha: 0.3)),
                  ),
                  child: Text(
                    _formatKalanSure(_kalanSure),
                    style: TextStyle(
                      fontFamily: 'Lora',
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 2.0,
                      color: tema.vurguAltin,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Pratik Yap (Yeniden Çöz) Butonu
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: tema.vurguAltin.withValues(alpha: 0.6)),
              foregroundColor: tema.vurguAltin,
              padding: const EdgeInsets.symmetric(vertical: 13),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
            onPressed: _pratikYenidenBaslat,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: Text(
              Ceviri.sec(
                dil,
                tr: 'Soruları Yeniden Çöz (Pratik Yap)',
                en: 'Retake Today\'s Questions (Practice)',
                de: 'Fragen erneut lösen (Übungsmodus)',
                fr: 'Refaire les questions (Mode entraînement)',
                ar: 'إعادة حل أسئلة اليوم (تدريب)',
              ),
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
            ),
          ),
          const SizedBox(height: 20),

          // Bugünün 5 Sorusunun İncelemesi (Review)
          Text(
            Ceviri.sec(
              dil,
              tr: 'Bugünün Soruları ve Hikmetleri',
              en: 'Question Review & Tafsir Notes',
              de: 'Heutige Fragen & Erläuterungen',
              fr: 'Révision des questions & sagesses',
              ar: 'مراجعة أسئلة اليوم وتفسيرها',
            ),
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
              color: tema.vurguAltin,
            ),
          ),
          const SizedBox(height: 10),
          for (int i = 0; i < _sorular.length; i++) ...[
            _soruIncelemeKarti(
              sira: i + 1,
              soru: _sorular[i],
              secilenIdx: _secilenCevaplar[i],
              tema: tema,
              dil: dil,
            ),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }

  Widget _soruIncelemeKarti({
    required int sira,
    required QuizSoruModel soru,
    required int? secilenIdx,
    required ModernTema tema,
    required String dil,
  }) {
    final dogruMu = secilenIdx == soru.dogruIndex;
    final secenekler = soru.secenekler(dil);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: tema.kartRengi,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: tema.vurguAltin.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                dogruMu ? Icons.check_circle_rounded : Icons.cancel_rounded,
                color: dogruMu ? const Color(0xFF2ECC71) : const Color(0xFFE74C3C),
                size: 18,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '$sira. ${soru.soru(dil)}',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: tema.yaziRengi,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '✓ ${Ceviri.sec(dil, tr: 'Doğru: ', en: 'Correct: ', de: 'Richtig: ', fr: 'Correct : ', ar: 'الصحيح: ')}${secenekler[soru.dogruIndex]}',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Color(0xFF2ECC71),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            soru.aciklama(dil),
            style: TextStyle(
              fontSize: 11.5,
              color: tema.ikincilYazi,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}
