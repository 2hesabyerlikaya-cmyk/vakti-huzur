import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:home_widget/home_widget.dart';
import 'prayer_location_calendar_service.dart';
import 'quran_hadith_data.dart';
import 'translations_and_logo.dart';
import 'zikirmatik_ve_esmaul_husna.dart';
import 'web_shim_io.dart' if (dart.library.js_interop) 'package:web/web.dart' as web;

// ============================================================================
// VAKT-İ BERAAT — ANDROID (SAMSUNG VB.) & iOS ANA EKRAN / KİLİT EKRANI WİDGET SERVİSİ
// 5 AYRI WİDGET DESTEĞİ:
// 1. Günün Ayeti
// 2. Günün Hadisi
// 3. Sıradaki Namaz
// 4. 6 Vakit Çizelgesi
// 5. Günlük Zikir
// ============================================================================

class GunlukWidgetAyetModel {
  final String arapca;
  final String mealTr;
  final String mealEn;
  final String mealDe;
  final String mealFr;
  final String kaynakTr;
  final String kaynakEn;
  final String kaynakDe;
  final String kaynakFr;

  const GunlukWidgetAyetModel({
    required this.arapca,
    required this.mealTr,
    required this.mealEn,
    required this.mealDe,
    required this.mealFr,
    required this.kaynakTr,
    required this.kaynakEn,
    required this.kaynakDe,
    required this.kaynakFr,
  });

  String meal(String dil) => Ceviri.sec(
        dil,
        tr: mealTr,
        en: mealEn,
        de: mealDe,
        fr: mealFr,
      );

  String kaynak(String dil) => Ceviri.sec(
        dil,
        tr: kaynakTr,
        en: kaynakEn,
        de: kaynakDe,
        fr: kaynakFr,
      );
}

const List<GunlukWidgetAyetModel> kSecmeWidgetAyetleri = [
  GunlukWidgetAyetModel(
    arapca: 'أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ',
    mealTr: '“Biliniz ki, kalpler ancak Allah’ı anmakla (zikirle) huzur bulur.”',
    mealEn: '“Unquestionably, by the remembrance of Allah do hearts find rest.”',
    mealDe: '„Wahrlich, im Gedenken Allahs finden die Herzen Ruhe.“',
    mealFr: '« N’est-ce point par l’évocation d’Allah que se tranquillisent les cœurs ? »',
    kaynakTr: 'Ra’d Suresi, 28. Ayet',
    kaynakEn: 'Surah Ar-Ra’d, 28',
    kaynakDe: 'Sure Ar-Ra’d, Vers 28',
    kaynakFr: 'Sourate Ar-Ra’d, 28',
  ),
  GunlukWidgetAyetModel(
    arapca: 'فَإِنَّ مَعَ الْعُسْرِ يُسْرًا ۝ إِنَّ مَعَ الْعُسْرِ يُسْرًا',
    mealTr: '“Şüphesiz güçlükle beraber bir kolaylık vardır. Gerçekten, güçlükle beraber bir kolaylık vardır.”',
    mealEn: '“For indeed, with hardship comes ease. Indeed, with hardship comes ease.”',
    mealDe: '„Wahrlich, mit der Erschwernis ist Erleichterung. Wahrlich, mit der Erschwernis ist Erleichterung.“',
    mealFr: '« Car vraiment, avec la difficulté il y a une facilité. Oui, avec la difficulté il y a une facilité. »',
    kaynakTr: 'İnşirah Suresi, 5-6. Ayetler',
    kaynakEn: 'Surah Ash-Sharh, 5-6',
    kaynakDe: 'Sure Asch-Scharh, 5-6',
    kaynakFr: 'Sourate Ach-Charh, 5-6',
  ),
  GunlukWidgetAyetModel(
    arapca: 'يَا أَيُّهَا الَّذِينَ آمَنُوا اسْتَعِينُوا بِالصَّبْرِ وَالصَّلَاةِ إِنَّ اللَّهَ مَعَ الصَّابِرِينَ',
    mealTr: '“Ey iman edenler! Sabır ve namaz ile Allah’tan yardım dileyin. Şüphesiz Allah sabredenlerle beraberdir.”',
    mealEn: '“O you who have believed, seek help through patience and prayer. Indeed, Allah is with the patient.”',
    mealDe: '„O die ihr glaubt, sucht Hilfe in der Geduld und im Gebet! Gewiss, Allah ist mit den Standhaften.“',
    mealFr: '« Ô les croyants ! Cherchez secours dans l’endurance et la Salât. Car Allah est avec les endurants. »',
    kaynakTr: 'Bakara Suresi, 153. Ayet',
    kaynakEn: 'Surah Al-Baqarah, 153',
    kaynakDe: 'Sure Al-Baqara, Vers 153',
    kaynakFr: 'Sourate Al-Baqara, 153',
  ),
  GunlukWidgetAyetModel(
    arapca: 'لَا يُكَلِّفُ اللَّهُ نَفْسًا إِلَّا وُسْعَهَا',
    mealTr: '“Allah hiçbir kimseye gücünün yettiğinden başkasını yüklemez.”',
    mealEn: '“Allah does not charge a soul except within its capacity.”',
    mealDe: '„Allah erlegt keiner Seele mehr auf, als sie zu leisten vermag.“',
    mealFr: '« Allah n’impose à aucune âme une charge supérieure à sa capacité. »',
    kaynakTr: 'Bakara Suresi, 286. Ayet',
    kaynakEn: 'Surah Al-Baqarah, 286',
    kaynakDe: 'Sure Al-Baqara, Vers 286',
    kaynakFr: 'Sourate Al-Baqara, 286',
  ),
  GunlukWidgetAyetModel(
    arapca: 'وَإِذَا سَأَلَكَ عِبَادِي عَنِّي فَإِنِّي قَرِيبٌ أُجِيبُ دَعْوَةَ الدَّاعِ إِذَا دَعَانِ',
    mealTr: '“Kullarım beni senden sorarlarsa, bilsinler ki gerçekten ben onlara çok yakınım. Bana dua edince dua edenin duasına icabet ederim.”',
    mealEn: '“When My servants ask you concerning Me, indeed I am near. I respond to the invocation of the supplicant.”',
    mealDe: '„Und wenn Meine Diener dich nach Mir fragen, so bin Ich nahe; Ichantworte dem Ruf des Bittenden, wenn er Mich anruft.“',
    mealFr: '« Et quand Mes serviteurs t’interrogent sur Moi, alors Je suis tout proche : Je réponds à l’appel de celui qui Me prie. »',
    kaynakTr: 'Bakara Suresi, 186. Ayet',
    kaynakEn: 'Surah Al-Baqarah, 186',
    kaynakDe: 'Sure Al-Baqara, Vers 186',
    kaynakFr: 'Sourate Al-Baqara, 186',
  ),
  GunlukWidgetAyetModel(
    arapca: 'وَمَنْ يَتَّقِ اللَّهَ يَجْعَلْ لَهُ مَخْرَجًا ۝ وَيَرْزُقْهُ مِنْ حَيْثُ لَا يَحْتَسِبُ',
    mealTr: '“Kim Allah’tan korkup sakınırsa, Allah ona bir çıkış yolu ihsan eder ve onu ummadığı yerden rızıklandırır.”',
    mealEn: '“Whoever fears Allah, He will make for him a way out and provide for him from where he does not expect.”',
    mealDe: '„Und wer Allah fürchtet, dem schafft Er einen Ausweg und versorgt ihn, von wo er nicht damit rechnet.“',
    mealFr: '« Et quiconque craint Allah, Il lui donnera une issue favorable, et lui accordera Ses dons par des moyens insoupçonnés. »',
    kaynakTr: 'Talâk Suresi, 2-3. Ayetler',
    kaynakEn: 'Surah At-Talaq, 2-3',
    kaynakDe: 'Sure At-Talaq, 2-3',
    kaynakFr: 'Sourate At-Talaq, 2-3',
  ),
  GunlukWidgetAyetModel(
    arapca: 'رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الْآخِرَةِ حَسَنَةً وَقِنَا عَذَابَ النَّارِ',
    mealTr: '“Rabbimiz! Bize dünyada da iyilik ve güzellik ver, ahirette de iyilik ve güzellik ver; bizi ateş azabından koru.”',
    mealEn: '“Our Lord! Grant us good in this world and good in the Hereafter, and protect us from the Fire.”',
    mealDe: '„Unser Herr, gib uns im Diesseits Gutes und im Jenseits Gutes und bewahre uns vor der Strafe des Feuers!“',
    mealFr: '« Seigneur ! Accorde-nous belle part ici-bas, et belle part aussi dans l’au-delà ; et protège-nous du châtiment du Feu. »',
    kaynakTr: 'Bakara Suresi, 201. Ayet',
    kaynakEn: 'Surah Al-Baqarah, 201',
    kaynakDe: 'Sure Al-Baqara, Vers 201',
    kaynakFr: 'Sourate Al-Baqara, 201',
  ),
  GunlukWidgetAyetModel(
    arapca: 'وَمَا تَوْفِيقِي إِلَّا بِاللَّهِ ۚ عَلَيْهِ تَوَكَّلْتُ وَإِلَيْهِ أُنِيبُ',
    mealTr: '“Başarım ancak Allah’ın yardımı iledir. Ben yalnızca O’na tevekkül ettim ve ancak O’na yöneliyorum.”',
    mealEn: '“And my success is not but through Allah. Upon Him I have relied, and to Him I return.”',
    mealDe: '„Und mein Erfolg liegt nur bei Allah. Auf Ihn verlasse ich mich, und zu Ihm wende ich mich reumütig.“',
    mealFr: '« Et ma réussite ne dépend que d’Allah. En Lui je place ma confiance, et c’est vers Lui que je reviens repentant. »',
    kaynakTr: 'Hûd Suresi, 88. Ayet',
    kaynakEn: 'Surah Hud, 88',
    kaynakDe: 'Sure Hud, Vers 88',
    kaynakFr: 'Sourate Houd, 88',
  ),
  GunlukWidgetAyetModel(
    arapca: 'إِنَّ اللَّهَ وَمَلَائِكَتَهُ يُصَلُّونَ عَلَى النَّبِيِّ ۚ يَا أَيُّهَا الَّذِينَ آمَنُوا صَلُّوا عَلَيْهِ وَسَلِّمُوا تَسْلِيمًا',
    mealTr: '“Şüphesiz Allah ve melekleri Peygamber’e salât ediyorlar. Ey iman edenler! Siz de ona salât edin ve tam bir teslimiyetle selam verin.”',
    mealEn: '“Indeed, Allah and His angels send blessings upon the Prophet. O you who have believed, ask Allah to bless him and grant him peace.”',
    mealDe: '„Gewiss, Allah und Seine Engel sprechen den Segen über den Propheten. O die ihr glaubt, sprecht den Segen über ihn und grüßt ihn!“',
    mealFr: '« Certes, Allah et Ses Anges prient sur le Prophète ; ô vous qui croyez, priez sur lui et adressez-lui vos salutations. »',
    kaynakTr: 'Ahzâb Suresi, 56. Ayet',
    kaynakEn: 'Surah Al-Ahzab, 56',
    kaynakDe: 'Sure Al-Ahzab, Vers 56',
    kaynakFr: 'Sourate Al-Ahzab, 56',
  ),
  GunlukWidgetAyetModel(
    arapca: 'وَقُلْ رَبِّ زِدْنِي عِلْمًا',
    mealTr: '“De ki: Rabbim! İlmimi ve hikmetimi artır.”',
    mealEn: '“And say: My Lord, increase me in knowledge.”',
    mealDe: '„Und sag: Mein Herr, mehre mein Wissen!“',
    mealFr: '« Et dis : Ô mon Seigneur, accrois mes connaissances ! »',
    kaynakTr: 'Tâhâ Suresi, 114. Ayet',
    kaynakEn: 'Surah Ta-Ha, 114',
    kaynakDe: 'Sure Ta-Ha, Vers 114',
    kaynakFr: 'Sourate Ta-Ha, 114',
  ),
  GunlukWidgetAyetModel(
    arapca: 'فَاذْكُرُونِي أَذْكُرْكُمْ وَاشْكُرُوا لِي وَلَا تَكْفُرُونِ',
    mealTr: '“Öyleyse siz beni anın ki ben de sizi anayım. Bana şükredin, sakın nankörlük etmeyin.”',
    mealEn: '“So remember Me; I will remember you. And be grateful to Me and do not deny Me.”',
    mealDe: '„So gedenkt Meiner, damit Ich eurer gedenke; und seid Mir dankbar und seid nicht undankbar!“',
    mealFr: '« Souvenez-vous de Moi donc, Je vous récompenserai. Remerciez-Moi et ne soyez pas ingrats envers Moi. »',
    kaynakTr: 'Bakara Suresi, 152. Ayet',
    kaynakEn: 'Surah Al-Baqarah, 152',
    kaynakDe: 'Sure Al-Baqara, Vers 152',
    kaynakFr: 'Sourate Al-Baqara, 152',
  ),
  GunlukWidgetAyetModel(
    arapca: 'قُلْ يَا عِبَادِيَ الَّذِينَ أَسْرَفُوا عَلَىٰ أَنْفُسِهِمْ لَا تَقْنَطُوا مِنْ رَحْمَةِ اللَّهِ',
    mealTr: '“De ki: Ey kendi nefisleri aleyhine haddi aşan kullarım! Allah’ın rahmetinden ümidinizi kesmeyin.”',
    mealEn: '“Say: O My servants who have transgressed against themselves, do not despair of the mercy of Allah.”',
    mealDe: '„Sag: O Meine Diener, die ihr gegen euch selbst maßlos gewesen seid, verliert nicht die Hoffnung auf Allahs Barmherzigkeit!“',
    mealFr: '« Dis : Ô Mes serviteurs qui avez commis des excès à votre propre détriment, ne désespérez pas de la miséricorde d’Allah. »',
    kaynakTr: 'Zümer Suresi, 53. Ayet',
    kaynakEn: 'Surah Az-Zumar, 53',
    kaynakDe: 'Sure Az-Zumar, Vers 53',
    kaynakFr: 'Sourate Az-Zoumar, 53',
  ),
  GunlukWidgetAyetModel(
    arapca: 'وَهُوَ مَعَكُمْ أَيْنَ مَا كُنْتُمْ ۚ وَاللَّهُ بِمَا تَعْمَلُونَ بَصِيرٌ',
    mealTr: '“Nerede olursanız olun O sizinle beraberdir. Allah yaptıklarınızı hakkıyla görendir.”',
    mealEn: '“And He is with you wherever you are. And Allah is Seeing of what you do.”',
    mealDe: '„Und Er ist mit euch, wo immer ihr seid. Und Allah sieht wohl, was ihr tut.“',
    mealFr: '« Et Il est avec vous où que vous soyez. Et Allah observe parfaitement ce que vous faites. »',
    kaynakTr: 'Hadîd Suresi, 4. Ayet',
    kaynakEn: 'Surah Al-Hadid, 4',
    kaynakDe: 'Sure Al-Hadid, Vers 4',
    kaynakFr: 'Sourate Al-Hadid, 4',
  ),
  GunlukWidgetAyetModel(
    arapca: 'حَسْبُنَا اللَّهُ وَنِعْمَ الْوَكِيلُ',
    mealTr: '“Allah bize yeter! O ne güzel vekildir.”',
    mealEn: '“Sufficient for us is Allah, and He is the best Disposer of affairs.”',
    mealDe: '„Allah genügt uns, und wie trefflich ist der Sachwalter!“',
    mealFr: '« Allah nous suffit ; Il est notre meilleur garant. »',
    kaynakTr: 'Âl-i İmrân Suresi, 173. Ayet',
    kaynakEn: 'Surah Ali ’Imran, 173',
    kaynakDe: 'Sure Al-Imran, Vers 173',
    kaynakFr: 'Sourate Al-Imran, 173',
  ),
  GunlukWidgetAyetModel(
    arapca: 'إِنَّ اللَّهَ يَأْمُرُ بِالْعَدْلِ وَالْإِحْسَانِ وَإِيتَاءِ ذِي الْقُرْبَىٰ',
    mealTr: '“Şüphesiz Allah adaleti, iyilik yapmayı ve yakınlara yardım etmeyi emreder.”',
    mealEn: '“Indeed, Allah orders justice and good conduct and giving to relatives.”',
    mealDe: '„Gewiss, Allah gebietet Gerechtigkeit, gütiges Handeln und Freigebigkeit gegenüber den Verwandten.“',
    mealFr: '« Certes, Allah commande l’équité, la bienfaisance et l’assistance aux proches. »',
    kaynakTr: 'Nahl Suresi, 90. Ayet',
    kaynakEn: 'Surah An-Nahl, 90',
    kaynakDe: 'Sure An-Nahl, Vers 90',
    kaynakFr: 'Sourate An-Nahl, 90',
  ),
  GunlukWidgetAyetModel(
    arapca: 'وَلَسَوْفَ يُعْطِيكَ رَبُّكَ فَتَرْضَىٰ',
    mealTr: '“Şüphesiz Rabbin sana (nice nimetler) verecek ve sen de hoşnut olacaksın.”',
    mealEn: '“And your Lord is going to give you, and you will be satisfied.”',
    mealDe: '„Und dein Herr wird dir gewiss geben, und du wirst zufrieden sein.“',
    mealFr: '« Ton Seigneur t’accordera certes Ses faveurs, et alors tu seras satisfait. »',
    kaynakTr: 'Duhâ Suresi, 5. Ayet',
    kaynakEn: 'Surah Ad-Duhaa, 5',
    kaynakDe: 'Sure Ad-Duha, Vers 5',
    kaynakFr: 'Sourate Ad-Douha, 5',
  ),
];

class WidgetAyarlariModel {
  final String icerikModu; // 'otomatik', 'ayet', 'hadis'
  final int seciliIndeksOffset;
  final int seciliWidgetSekmesi; // 0..4

  const WidgetAyarlariModel({
    this.icerikModu = 'otomatik',
    this.seciliIndeksOffset = 0,
    this.seciliWidgetSekmesi = 0,
  });

  WidgetAyarlariModel copyWith({
    String? icerikModu,
    int? seciliIndeksOffset,
    int? seciliWidgetSekmesi,
  }) {
    return WidgetAyarlariModel(
      icerikModu: icerikModu ?? this.icerikModu,
      seciliIndeksOffset: seciliIndeksOffset ?? this.seciliIndeksOffset,
      seciliWidgetSekmesi: seciliWidgetSekmesi ?? this.seciliWidgetSekmesi,
    );
  }

  Map<String, dynamic> toJson() => {
        'icerikModu': icerikModu,
        'seciliIndeksOffset': seciliIndeksOffset,
        'seciliWidgetSekmesi': seciliWidgetSekmesi,
      };

  factory WidgetAyarlariModel.fromJson(Map<String, dynamic> m) {
    return WidgetAyarlariModel(
      icerikModu: (m['icerikModu'] as String?) ?? 'otomatik',
      seciliIndeksOffset: (m['seciliIndeksOffset'] as int?) ?? 0,
      seciliWidgetSekmesi: (m['seciliWidgetSekmesi'] as int?) ?? 0,
    );
  }
}

class VaktiHuzurWidgetServisi {
  static const String _storageKey = 'vakti_huzur_widget_ayarlari_v2';
  static bool _groupConfigured = false;

  static final ValueNotifier<WidgetAyarlariModel> ayarlarNotifier =
      ValueNotifier<WidgetAyarlariModel>(_yukle());

  static WidgetAyarlariModel _yukle() {
    try {
      final raw = web.window.localStorage.getItem(_storageKey);
      if (raw != null && raw.isNotEmpty) {
        return WidgetAyarlariModel.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      }
    } catch (_) {}
    return const WidgetAyarlariModel();
  }

  static void _kaydet(WidgetAyarlariModel yeni) {
    ayarlarNotifier.value = yeni;
    try {
      web.window.localStorage.setItem(_storageKey, jsonEncode(yeni.toJson()));
    } catch (_) {}
  }

  /// Günün Ayeti bilgisini döndürür (Yılın gününe göre her gece 00:00'da otomatik değişir)
  static ({String baslik, String arapca, String meal, String kaynak}) gununAyetiniGetir({
    required String dil,
    int offset = 0,
  }) {
    final simdi = DateTime.now();
    final dayOfYear = simdi.difference(DateTime(simdi.year, 1, 1)).inDays + 1;
    final idx = (dayOfYear + offset).abs() % kSecmeWidgetAyetleri.length;
    final a = kSecmeWidgetAyetleri[idx];
    return (
      baslik: Ceviri.sec(
        dil,
        tr: 'Vakt-i Beraat • Günün Ayeti',
        en: 'Vakt-i Beraat • Verse of the Day',
        de: 'Vakt-i Beraat • Vers des Tages',
        fr: 'Vakt-i Beraat • Verset du Jour',
        ar: 'Vakt-i Beraat • آية اليوم',
      ),
      arapca: a.arapca,
      meal: a.meal(dil),
      kaynak: a.kaynak(dil),
    );
  }

  /// Günün Hadisi bilgisini döndürür (Yılın gününe göre her gece 00:00'da otomatik değişir)
  static ({String baslik, String arapca, String meal, String kaynak}) gununHadisiniGetir({
    required String dil,
    int offset = 0,
  }) {
    final simdi = DateTime.now();
    final dayOfYear = simdi.difference(DateTime(simdi.year, 1, 1)).inDays + 1;
    final idx = (dayOfYear + offset).abs() % kSahihHadisHavuzu.length;
    final h = kSahihHadisHavuzu[idx];
    return (
      baslik: Ceviri.sec(
        dil,
        tr: 'Vakt-i Beraat • Günün Hadisi',
        en: 'Vakt-i Beraat • Hadith of the Day',
        de: 'Vakt-i Beraat • Hadith des Tages',
        fr: 'Vakt-i Beraat • Hadith du Jour',
        ar: 'Vakt-i Beraat • حديث اليوم',
      ),
      arapca: h['arapca'] ?? '',
      meal: hadisMealGetir(idx, dil),
      kaynak: dil == 'TR'
          ? (h['kaynakKisaTr'] ?? h['kaynakKisa'] ?? '')
          : (h['kaynakKisaEn'] ?? h['kaynakKisa'] ?? ''),
    );
  }

  /// Günlük Zikir bilgisini döndürür
  static ({String arapca, String okunus, String anlam, String sayac}) gunlukZikirGetir({
    required String dil,
  }) {
    final toplam = ZikirmatikHafizaServisi.toplamZikirNotifier.value;
    return (
      arapca: 'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ',
      okunus: 'Sübhânallâhi ve bi-hamdihî',
      anlam: Ceviri.sec(
        dil,
        tr: '“Allah’ı hamd ile noksan sıfatlardan tenzih ederim.”',
        en: '“Glory be to Allah and His is the praise.”',
        de: '„Gepriesen sei Allah und Ihm gebührt alles Lob.“',
        fr: '« Gloire et pureté à Allah, et à Lui la louange. »',
      ),
      sayac: '$toplam / 100',
    );
  }

  /// Verilen vakit modeli için sistem saatine göre (bugün + yarın çok günlük takviminden)
  /// sıradaki vakti, vakit saatini, o anki vakti, kalan süreyi ve hedef timestamp'i hesaplar
  static ({
    String key,
    String ad,
    String saat,
    String mevcutAd,
    Duration kalan,
    int hedefTimestampMs,
    String kalanMetin,
  }) siradakiVakitVeKalanHesapla(CanliNamazVakitleriModel v, String dil, {DateTime? refZaman}) {
    final simdi = refZaman ?? DateTime.now();
    final bugunVakit = v.tarihIcinVakitler(simdi);
    final liste = <(String, String)>[
      ('imsak', bugunVakit['imsak'] ?? v.imsak),
      ('gunes', bugunVakit['gunes'] ?? v.gunes),
      ('ogle', bugunVakit['ogle'] ?? v.ogle),
      ('ikindi', bugunVakit['ikindi'] ?? v.ikindi),
      ('aksam', bugunVakit['aksam'] ?? v.aksam),
      ('yatsi', bugunVakit['yatsi'] ?? v.yatsi),
    ];

    for (int i = 0; i < liste.length; i++) {
      final (k, s) = liste[i];
      final parcalar = s.trim().split(':');
      if (parcalar.length >= 2) {
        final h = int.tryParse(parcalar[0]) ?? 0;
        final m = int.tryParse(parcalar[1]) ?? 0;
        final aday = DateTime(simdi.year, simdi.month, simdi.day, h, m);
        if (aday.isAfter(simdi)) {
          final fark = aday.difference(simdi);
          final saatStr = fark.inHours.toString().padLeft(2, '0');
          final dk = (fark.inMinutes % 60).toString().padLeft(2, '0');
          final mevcutKey = i == 0 ? 'yatsi' : liste[i - 1].$1;
          return (
            key: k,
            ad: Ceviri.m(dil, k),
            saat: s,
            mevcutAd: Ceviri.m(dil, mevcutKey),
            kalan: fark,
            hedefTimestampMs: aday.millisecondsSinceEpoch,
            kalanMetin: '${saatStr}s ${dk}dk',
          );
        }
      }
    }

    final yarinVakit = v.yarinVakitleri(refZaman: simdi);
    final yarinImsakStr = yarinVakit['imsak'] ?? v.imsak;
    final imsakParca = yarinImsakStr.trim().split(':');
    final ih = imsakParca.length >= 2 ? (int.tryParse(imsakParca[0]) ?? 5) : 5;
    final im = imsakParca.length >= 2 ? (int.tryParse(imsakParca[1]) ?? 48) : 48;
    final yarinImsak = DateTime(simdi.year, simdi.month, simdi.day + 1, ih, im);
    final fark = yarinImsak.difference(simdi);
    final saatStr = fark.inHours.toString().padLeft(2, '0');
    final dk = (fark.inMinutes % 60).toString().padLeft(2, '0');
    return (
      key: 'imsak',
      ad: Ceviri.m(dil, 'imsak'),
      saat: yarinImsakStr,
      mevcutAd: Ceviri.m(dil, 'yatsi'),
      kalan: fark,
      hedefTimestampMs: yarinImsak.millisecondsSinceEpoch,
      kalanMetin: '${saatStr}s ${dk}dk',
    );
  }

  /// Hedef namaz vaktinin tam sistem zaman damgasını (epoch milliseconds) hesaplar
  static int _hedefVakitTimestampMsHesapla(CanliNamazVakitleriModel v, DateTime simdi) {
    return siradakiVakitVeKalanHesapla(v, 'TR', refZaman: simdi).hedefTimestampMs;
  }

  /// Hem Android hem iOS ana ekran & kilit ekranı widget'larının verilerini
  /// (bugün + yarın + çok günlük takvim dahil) yerel depolamaya yazar ve tüm widget'ları yeniler.
  static Future<bool> widgetVerileriniSenkronizeEt({
    required CanliNamazVakitleriModel vakitModel,
    required String siradakiVakitAdi,
    required String kalanSureMetni,
    required String dil,
    WidgetAyarlariModel? yeniAyar,
  }) async {
    if (yeniAyar != null) {
      _kaydet(yeniAyar);
    }

    final ayar = yeniAyar ?? ayarlarNotifier.value;
    final ayet = gununAyetiniGetir(dil: dil, offset: ayar.seciliIndeksOffset);
    final hadis = gununHadisiniGetir(dil: dil, offset: ayar.seciliIndeksOffset);
    final zikir = gunlukZikirGetir(dil: dil);

    if (kIsWeb) {
      return true;
    }

    try {
      final simdi = DateTime.now();
      final yarin = DateTime(simdi.year, simdi.month, simdi.day + 1);
      final bugunIso = CanliNamazVakitleriModel.isoTarihAnahtari(simdi);
      final yarinIso = CanliNamazVakitleriModel.isoTarihAnahtari(yarin);
      final bugunVakit = vakitModel.tarihIcinVakitler(simdi);
      final yarinVakit = vakitModel.yarinVakitleri(refZaman: simdi);
      final canli = siradakiVakitVeKalanHesapla(vakitModel, dil, refZaman: simdi);

      // Çok günlük takvim JSON'u (bugün + yarın kesin dahil, varsa önümüzdeki 30 güne kadar)
      final Map<String, Map<String, String>> paylasilanTakvim = {
        ...vakitModel.gunlukVakitTakvimi,
        bugunIso: bugunVakit,
        yarinIso: yarinVakit,
      };
      final takvimJson = jsonEncode(paylasilanTakvim);

      // Sideloadly (ücretsiz Apple ID) ve App Store ortak uyumluluğu için:
      // Verileri hem standart localStorage/SharedPreferences içine hem de HomeWidget AppGroup içine kaydet.
      final siradakiStr = Ceviri.sec(
        dil,
        tr: 'Sıradaki: ${canli.ad}',
        en: 'Next: ${canli.ad}',
        de: 'Nächstes: ${canli.ad}',
        fr: 'Suivante : ${canli.ad}',
      );
      final etiketImsak = Ceviri.m(dil, 'imsak');
      final etiketGunes = Ceviri.m(dil, 'gunes');
      final etiketOgle = Ceviri.m(dil, 'ogle');
      final etiketIkindi = Ceviri.m(dil, 'ikindi');
      final etiketAksam = Ceviri.m(dil, 'aksam');
      final etiketYatsi = Ceviri.m(dil, 'yatsi');

      final Map<String, String> tumWidgetVerileri = {
        'widget_konum': vakitModel.konumAdi,
        'widget_hicri_tarih': dil == 'TR' ? vakitModel.hicriTarihTr : vakitModel.hicriTarihEn,
        'widget_siradaki_vakit': siradakiStr,
        'widget_siradaki_vakit_saat': canli.saat,
        'widget_mevcut_vakit': canli.mevcutAd,
        'widget_kalan_sure': canli.kalanMetin,
        'widget_tarih_iso': bugunIso,
        'widget_yarin_tarih_iso': yarinIso,
        'widget_imsak': bugunVakit['imsak'] ?? vakitModel.imsak,
        'widget_gunes': bugunVakit['gunes'] ?? vakitModel.gunes,
        'widget_ogle': bugunVakit['ogle'] ?? vakitModel.ogle,
        'widget_ikindi': bugunVakit['ikindi'] ?? vakitModel.ikindi,
        'widget_aksam': bugunVakit['aksam'] ?? vakitModel.aksam,
        'widget_yatsi': bugunVakit['yatsi'] ?? vakitModel.yatsi,
        'widget_yarin_imsak': yarinVakit['imsak'] ?? vakitModel.imsak,
        'widget_yarin_gunes': yarinVakit['gunes'] ?? vakitModel.gunes,
        'widget_yarin_ogle': yarinVakit['ogle'] ?? vakitModel.ogle,
        'widget_yarin_ikindi': yarinVakit['ikindi'] ?? vakitModel.ikindi,
        'widget_yarin_aksam': yarinVakit['aksam'] ?? vakitModel.aksam,
        'widget_yarin_yatsi': yarinVakit['yatsi'] ?? vakitModel.yatsi,
        'widget_gunluk_vakitler_json': takvimJson,
        'widget_etiket_imsak': etiketImsak,
        'widget_etiket_gunes': etiketGunes,
        'widget_etiket_ogle': etiketOgle,
        'widget_etiket_ikindi': etiketIkindi,
        'widget_etiket_aksam': etiketAksam,
        'widget_etiket_yatsi': etiketYatsi,
        'widget_ayet_baslik': ayet.baslik,
        'widget_ayet_arapca': ayet.arapca,
        'widget_ayet_meal': ayet.meal,
        'widget_ayet_kaynak': ayet.kaynak,
        'widget_hadis_baslik': hadis.baslik,
        'widget_hadis_arapca': hadis.arapca,
        'widget_hadis_meal': hadis.meal,
        'widget_hadis_kaynak': hadis.kaynak,
        'widget_zikir_arapca': zikir.arapca,
        'widget_zikir_okunus': zikir.okunus,
        'widget_zikir_anlam': zikir.anlam,
        'widget_zikir_sayac': zikir.sayac,
      };
      tumWidgetVerileri.forEach((k, v) {
        try {
          web.window.localStorage.setItem(k, v);
        } catch (_) {}
      });

      if (!_groupConfigured) {
        _groupConfigured = true;
        try {
          await HomeWidget.setAppGroupId('group.com.berat.vaktiberaat');
        } catch (_) {}
      }

      final dayOfYear = simdi.difference(DateTime(simdi.year, 1, 1)).inDays + 1;
      final hedefTimestampMs = _hedefVakitTimestampMsHesapla(vakitModel, simdi);

      await Future.wait([
        // Dil, Günlük Rotasyon, Senkronizasyon, Konum Koordinatı ve Hedef Vakit Timestamp Bilgileri
        HomeWidget.saveWidgetData<String>('widget_dil', dil),
        HomeWidget.saveWidgetData<String>('widget_offset', ayar.seciliIndeksOffset.toString()),
        HomeWidget.saveWidgetData<String>('widget_son_gun', dayOfYear.toString()),
        HomeWidget.saveWidgetData<String>('widget_enlem', vakitModel.enlem.toStringAsFixed(6)),
        HomeWidget.saveWidgetData<String>('widget_boylam', vakitModel.boylam.toStringAsFixed(6)),
        HomeWidget.saveWidgetData<String>('widget_tarih_iso', bugunIso),
        HomeWidget.saveWidgetData<String>('widget_yarin_tarih_iso', yarinIso),
        HomeWidget.saveWidgetData<String>('widget_senkron_epoch_ms', simdi.millisecondsSinceEpoch.toString()),
        HomeWidget.saveWidgetData<String>('widget_hedef_timestamp_ms', hedefTimestampMs.toString()),

        // Bugün, Yarın ve Çok Günlük Takvim JSON (İnternetsiz / Arka Planda Kesin Senkronizasyon)
        HomeWidget.saveWidgetData<String>('widget_gunluk_vakitler_json', takvimJson),
        HomeWidget.saveWidgetData<String>('widget_konum', vakitModel.konumAdi),
        HomeWidget.saveWidgetData<String>(
          'widget_hicri_tarih',
          dil == 'TR' ? vakitModel.hicriTarihTr : vakitModel.hicriTarihEn,
        ),
        HomeWidget.saveWidgetData<String>('widget_siradaki_vakit', siradakiStr),
        HomeWidget.saveWidgetData<String>('widget_siradaki_vakit_saat', canli.saat),
        HomeWidget.saveWidgetData<String>('widget_mevcut_vakit', canli.mevcutAd),
        HomeWidget.saveWidgetData<String>('widget_kalan_sure', canli.kalanMetin),
        HomeWidget.saveWidgetData<String>('widget_imsak', bugunVakit['imsak'] ?? vakitModel.imsak),
        HomeWidget.saveWidgetData<String>('widget_gunes', bugunVakit['gunes'] ?? vakitModel.gunes),
        HomeWidget.saveWidgetData<String>('widget_ogle', bugunVakit['ogle'] ?? vakitModel.ogle),
        HomeWidget.saveWidgetData<String>('widget_ikindi', bugunVakit['ikindi'] ?? vakitModel.ikindi),
        HomeWidget.saveWidgetData<String>('widget_aksam', bugunVakit['aksam'] ?? vakitModel.aksam),
        HomeWidget.saveWidgetData<String>('widget_yatsi', bugunVakit['yatsi'] ?? vakitModel.yatsi),
        HomeWidget.saveWidgetData<String>('widget_yarin_imsak', yarinVakit['imsak'] ?? vakitModel.imsak),
        HomeWidget.saveWidgetData<String>('widget_yarin_gunes', yarinVakit['gunes'] ?? vakitModel.gunes),
        HomeWidget.saveWidgetData<String>('widget_yarin_ogle', yarinVakit['ogle'] ?? vakitModel.ogle),
        HomeWidget.saveWidgetData<String>('widget_yarin_ikindi', yarinVakit['ikindi'] ?? vakitModel.ikindi),
        HomeWidget.saveWidgetData<String>('widget_yarin_aksam', yarinVakit['aksam'] ?? vakitModel.aksam),
        HomeWidget.saveWidgetData<String>('widget_yarin_yatsi', yarinVakit['yatsi'] ?? vakitModel.yatsi),
        HomeWidget.saveWidgetData<String>('widget_etiket_imsak', etiketImsak),
        HomeWidget.saveWidgetData<String>('widget_etiket_gunes', etiketGunes),
        HomeWidget.saveWidgetData<String>('widget_etiket_ogle', etiketOgle),
        HomeWidget.saveWidgetData<String>('widget_etiket_ikindi', etiketIkindi),
        HomeWidget.saveWidgetData<String>('widget_etiket_aksam', etiketAksam),
        HomeWidget.saveWidgetData<String>('widget_etiket_yatsi', etiketYatsi),

        // Günün Ayeti
        HomeWidget.saveWidgetData<String>('widget_ayet_baslik', ayet.baslik),
        HomeWidget.saveWidgetData<String>('widget_ayet_arapca', ayet.arapca),
        HomeWidget.saveWidgetData<String>('widget_ayet_meal', ayet.meal),
        HomeWidget.saveWidgetData<String>('widget_ayet_kaynak', ayet.kaynak),

        // Günün Hadisi
        HomeWidget.saveWidgetData<String>('widget_hadis_baslik', hadis.baslik),
        HomeWidget.saveWidgetData<String>('widget_hadis_arapca', hadis.arapca),
        HomeWidget.saveWidgetData<String>('widget_hadis_meal', hadis.meal),
        HomeWidget.saveWidgetData<String>('widget_hadis_kaynak', hadis.kaynak),

        // Günlük Zikir
        HomeWidget.saveWidgetData<String>('widget_zikir_arapca', zikir.arapca),
        HomeWidget.saveWidgetData<String>('widget_zikir_okunus', zikir.okunus),
        HomeWidget.saveWidgetData<String>('widget_zikir_anlam', zikir.anlam),
        HomeWidget.saveWidgetData<String>('widget_zikir_sayac', zikir.sayac),

        // Geriye dönük uyumluluk (Legacy)
        HomeWidget.saveWidgetData<String>('widget_icerik_baslik', ayet.baslik),
        HomeWidget.saveWidgetData<String>('widget_icerik_arapca', ayet.arapca),
        HomeWidget.saveWidgetData<String>('widget_icerik_meal', ayet.meal),
        HomeWidget.saveWidgetData<String>('widget_icerik_kaynak', ayet.kaynak),
      ]);

      // Tüm Android & iOS Widget'larını (Kompakt Karma & Mini 2x1 / 2x2 dahil) anında tetikle
      await Future.wait([
        HomeWidget.updateWidget(
          name: 'VaktiHuzurNamazWidgetProvider',
          androidName: 'VaktiHuzurNamazWidgetProvider',
          iOSName: 'VaktiHuzurNamazWidget',
        ),
        HomeWidget.updateWidget(
          name: 'VaktiHuzurAyetWidgetProvider',
          androidName: 'VaktiHuzurAyetWidgetProvider',
          iOSName: 'VaktiHuzurAyetWidget',
        ),
        HomeWidget.updateWidget(
          name: 'VaktiHuzurHadisWidgetProvider',
          androidName: 'VaktiHuzurHadisWidgetProvider',
          iOSName: 'VaktiHuzurHadisWidget',
        ),
        HomeWidget.updateWidget(
          name: 'VaktiHuzurSiradakiWidgetProvider',
          androidName: 'VaktiHuzurSiradakiWidgetProvider',
          iOSName: 'VaktiHuzurSiradakiWidget',
        ),
        HomeWidget.updateWidget(
          name: 'VaktiHuzurZikirWidgetProvider',
          androidName: 'VaktiHuzurZikirWidgetProvider',
          iOSName: 'VaktiHuzurZikirWidget',
        ),
        HomeWidget.updateWidget(
          name: 'VaktiHuzurKarmaWidgetProvider',
          androidName: 'VaktiHuzurKarmaWidgetProvider',
          iOSName: 'VaktiHuzurKarmaWidget',
        ),
        HomeWidget.updateWidget(
          name: 'VaktiHuzurMini2x1WidgetProvider',
          androidName: 'VaktiHuzurMini2x1WidgetProvider',
          iOSName: 'VaktiHuzurMiniWidget',
        ),
        HomeWidget.updateWidget(
          name: 'VaktiHuzurMini2x2WidgetProvider',
          androidName: 'VaktiHuzurMini2x2WidgetProvider',
          iOSName: 'VaktiHuzurMiniWidget',
        ),
        HomeWidget.updateWidget(
          name: 'VaktiHuzurAyetHadisWidgetProvider',
          androidName: 'VaktiHuzurAyetHadisWidgetProvider',
          iOSName: 'VaktiHuzurAyetHadisWidget',
        ),
      ]);

      return true;
    } catch (_) {
      return false;
    }
  }

  /// Samsung / Android 8.0+ cihazlarda seçilen spesifik widget'ı ana ekrana ekleme penceresi açar
  /// 0: Ayet, 1: Hadis, 2: Sıradaki Namaz, 3: 6 Vakit Çizelgesi, 4: Günlük Zikir,
  /// 5: Kompakt Karma (Vakit + Ayet), 6: Mini 2x1, 7: Mini 2x2
  static Future<bool> androidAnaEkranaSabitle({required int widgetTipi}) async {
    if (kIsWeb) return false;
    try {
      final supported = await HomeWidget.isRequestPinWidgetSupported();
      if (supported == true) {
        String providerName;
        switch (widgetTipi) {
          case 0:
            providerName = 'VaktiHuzurAyetWidgetProvider';
            break;
          case 1:
            providerName = 'VaktiHuzurHadisWidgetProvider';
            break;
          case 2:
            providerName = 'VaktiHuzurSiradakiWidgetProvider';
            break;
          case 3:
            providerName = 'VaktiHuzurNamazWidgetProvider';
            break;
          case 4:
            providerName = 'VaktiHuzurZikirWidgetProvider';
            break;
          case 5:
            providerName = 'VaktiHuzurKarmaWidgetProvider';
            break;
          case 6:
            providerName = 'VaktiHuzurMini2x1WidgetProvider';
            break;
          case 7:
            providerName = 'VaktiHuzurMini2x2WidgetProvider';
            break;
          default:
            providerName = 'VaktiHuzurNamazWidgetProvider';
        }
        await HomeWidget.requestPinWidget(androidName: providerName);
        return true;
      }
    } catch (_) {}
    return false;
  }

  /// Uygulama içi "Kilit Ekranı & Widget Ayarları" penceresini açar
  static void panelGoster(
    BuildContext context, {
    required Color arkaPlan,
    required Color kartRengi,
    required Color vurguAltin,
    required Color yumusakAltin,
    required Color yaziRengi,
    required Color ikincilYazi,
    required String dil,
    CanliNamazVakitleriModel? vakitModel,
    String siradakiVakitAdi = 'Akşam',
    String kalanSureMetni = '01s 24dk',
  }) {
    final aktifVakit = vakitModel ??
        NamazVeKonumServisi.hafizadakiSonVakitleriGetir() ??
        CanliNamazVakitleriModel(
          konumAdi: 'İstanbul',
          enlem: 41.0082,
          boylam: 28.9784,
          imsak: '05:48',
          gunes: '07:14',
          ogle: '12:56',
          ikindi: '15:52',
          aksam: '18:24',
          yatsi: '19:44',
          hicriTarihTr: '14 Cemâziyelevvel 1448',
          hicriTarihEn: '14 Jumada al-Ula 1448 AH',
          hicriTarihAr: '١٤ جمادى الأولى ١٤٤٨ هـ',
          miladiTarihTr: '27 Ekim 2026 Salı',
          miladiTarihEn: 'Tuesday, 27 October 2026',
          miladiTarihAr: 'الثلاثاء 27 أكتوبر 2026 م',
          kibleAcisiDerece: 151.6,
          kabeMesafeKm: 2403,
        );

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _KilitEkraniVeWidgetAyarlariSheet(
        arkaPlan: arkaPlan,
        kartRengi: kartRengi,
        vurguAltin: vurguAltin,
        yumusakAltin: yumusakAltin,
        yaziRengi: yaziRengi,
        ikincilYazi: ikincilYazi,
        dil: dil,
        vakitModel: aktifVakit,
        siradakiVakitAdi: siradakiVakitAdi,
        kalanSureMetni: kalanSureMetni,
      ),
    );
  }
}

class _KilitEkraniVeWidgetAyarlariSheet extends StatefulWidget {
  final Color arkaPlan;
  final Color kartRengi;
  final Color vurguAltin;
  final Color yumusakAltin;
  final Color yaziRengi;
  final Color ikincilYazi;
  final String dil;
  final CanliNamazVakitleriModel vakitModel;
  final String siradakiVakitAdi;
  final String kalanSureMetni;

  const _KilitEkraniVeWidgetAyarlariSheet({
    required this.arkaPlan,
    required this.kartRengi,
    required this.vurguAltin,
    required this.yumusakAltin,
    required this.yaziRengi,
    required this.ikincilYazi,
    required this.dil,
    required this.vakitModel,
    required this.siradakiVakitAdi,
    required this.kalanSureMetni,
  });

  @override
  State<_KilitEkraniVeWidgetAyarlariSheet> createState() =>
      _KilitEkraniVeWidgetAyarlariSheetState();
}

class _KilitEkraniVeWidgetAyarlariSheetState
    extends State<_KilitEkraniVeWidgetAyarlariSheet> {
  int _onizlemePlatformIndex = 0; // 0: Samsung / Android, 1: iPhone (iOS)
  int _seciliWidgetTipi = 0; // 0: Ayet, 1: Hadis, 2: Sıradaki Namaz, 3: 6 Vakit, 4: Günlük Zikir
  late WidgetAyarlariModel _ayar;
  bool _guncelleniyor = false;

  @override
  void initState() {
    super.initState();
    _ayar = VaktiHuzurWidgetServisi.ayarlarNotifier.value;
    _seciliWidgetTipi = _ayar.seciliWidgetSekmesi;
  }

  Future<void> _simdiSenkronizeEt({WidgetAyarlariModel? yeniAyar, bool bildirimGoster = true}) async {
    if (yeniAyar != null) {
      setState(() => _ayar = yeniAyar);
    }
    setState(() => _guncelleniyor = true);
    HapticFeedback.mediumImpact();

    await VaktiHuzurWidgetServisi.widgetVerileriniSenkronizeEt(
      vakitModel: widget.vakitModel,
      siradakiVakitAdi: widget.siradakiVakitAdi,
      kalanSureMetni: widget.kalanSureMetni,
      dil: widget.dil,
      yeniAyar: _ayar.copyWith(seciliWidgetSekmesi: _seciliWidgetTipi),
    );

    if (!mounted) return;
    setState(() => _guncelleniyor = false);

    if (bildirimGoster) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: widget.kartRengi,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: widget.vurguAltin, width: 1.2),
          ),
          content: Row(
            children: [
              Icon(Icons.check_circle_rounded, color: widget.vurguAltin, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  Ceviri.sec(
                    widget.dil,
                    tr: '8 Vakt-i Beraat Widget’ının tüm verileri başarıyla güncellendi!',
                    en: 'All 8 Vakt-i Beraat Widgets successfully synced!',
                    de: 'Alle 8 Vakt-i Beraat Widgets erfolgreich synchronisiert!',
                    fr: 'Les 8 widgets Vakt-i Beraat ont été synchronisés avec succès !',
                  ),
                  style: TextStyle(
                    color: widget.yaziRengi,
                    fontWeight: FontWeight.w600,
                    fontSize: 12.5,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
  }

  Future<void> _anaEkranaSabitleTiklandi(int tip) async {
    HapticFeedback.mediumImpact();
    final ok = await VaktiHuzurWidgetServisi.androidAnaEkranaSabitle(widgetTipi: tip);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            Ceviri.sec(
              widget.dil,
              tr: 'Ana ekrana basılı tutup "Widget’lar" menüsünden Vakt-i Beraat’ı seçebilirsiniz.',
              en: 'Long-press the home screen and select Vakt-i Beraat from Widgets.',
              de: 'Halten Sie den Startbildschirm gedrückt und wählen Sie Vakt-i Beraat unter Widgets.',
              fr: 'Appuyez longuement sur l’écran d’accueil et sélectionnez Vakt-i Beraat dans Widgets.',
            ),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final dil = widget.dil;
    final v = widget.vakitModel;
    final ayet = VaktiHuzurWidgetServisi.gununAyetiniGetir(dil: dil, offset: _ayar.seciliIndeksOffset);
    final hadis = VaktiHuzurWidgetServisi.gununHadisiniGetir(dil: dil, offset: _ayar.seciliIndeksOffset);
    final zikir = VaktiHuzurWidgetServisi.gunlukZikirGetir(dil: dil);

    final widgetBasliklari = [
      {
        'ad': Ceviri.sec(
          dil,
          tr: '1. Günün Ayeti',
          en: '1. Verse of the Day',
          de: '1. Vers des Tages',
          fr: '1. Verset du Jour',
        ),
        'ikon': Icons.menu_book_rounded,
      },
      {
        'ad': Ceviri.sec(
          dil,
          tr: '2. Günün Hadisi',
          en: '2. Hadith of the Day',
          de: '2. Hadith des Tages',
          fr: '2. Hadith du Jour',
        ),
        'ikon': Icons.verified_rounded,
      },
      {
        'ad': Ceviri.sec(
          dil,
          tr: '3. Sıradaki Namaz',
          en: '3. Next Prayer',
          de: '3. Nächstes Gebet',
          fr: '3. Prochaine Prière',
        ),
        'ikon': Icons.hourglass_top_rounded,
      },
      {
        'ad': Ceviri.sec(
          dil,
          tr: '4. 6 Vakit Çizelgesi',
          en: '4. 6 Prayer Schedule',
          de: '4. 6-Gebetszeitenplan',
          fr: '4. Horaires des 6 Prières',
        ),
        'ikon': Icons.mosque_rounded,
      },
      {
        'ad': Ceviri.sec(
          dil,
          tr: '5. Günlük Zikir',
          en: '5. Daily Dhikr',
          de: '5. Tägliches Dhikr',
          fr: '5. Dhikr Quotidien',
        ),
        'ikon': Icons.touch_app_rounded,
      },
      {
        'ad': Ceviri.sec(
          dil,
          tr: '6. Karma (Vakit + Ayet)',
          en: '6. Combo (Prayer + Verse)',
          de: '6. Kombi (Gebet + Vers)',
          fr: '6. Duo (Prière + Verset)',
        ),
        'ikon': Icons.view_agenda_rounded,
      },
      {
        'ad': Ceviri.sec(
          dil,
          tr: '7. Mini Vakit (2x1)',
          en: '7. Mini Prayer (2x1)',
          de: '7. Mini-Gebet (2x1)',
          fr: '7. Mini Prière (2x1)',
        ),
        'ikon': Icons.short_text_rounded,
      },
      {
        'ad': Ceviri.sec(
          dil,
          tr: '8. Mini Vakit (2x2)',
          en: '8. Mini Prayer (2x2)',
          de: '8. Mini-Gebet (2x2)',
          fr: '8. Mini Prière (2x2)',
        ),
        'ikon': Icons.crop_square_rounded,
      },
    ];

    return DraggableScrollableSheet(
      initialChildSize: 0.90,
      minChildSize: 0.55,
      maxChildSize: 0.96,
      expand: false,
      builder: (context, scrollCtrl) {
        return Container(
          decoration: BoxDecoration(
            color: widget.arkaPlan,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border(top: BorderSide(color: widget.vurguAltin, width: 1.4)),
          ),
          child: SafeArea(
            top: false,
            child: ListView(
              controller: scrollCtrl,
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
              children: [
                // Tutamaç
                Center(
                  child: Container(
                    width: 46,
                    height: 4,
                    decoration: BoxDecoration(
                      color: widget.vurguAltin.withValues(alpha: 0.4),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // Başlık
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: widget.vurguAltin.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: widget.vurguAltin.withValues(alpha: 0.5)),
                      ),
                      child: Icon(Icons.widgets_rounded, color: widget.vurguAltin, size: 22),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            Ceviri.sec(
                              dil,
                              tr: '8 Farklı Widget & Kilit Ekranı',
                              en: '8 Home & Lock Screen Widgets',
                              de: '8 Start- & Sperrbildschirm-Widgets',
                              fr: '8 Widgets d’Accueil & Écran Verrouillé',
                              ar: '٨ ويدجت لشاشة القفل والرئيسية',
                            ),
                            style: TextStyle(
                              fontFamily: 'Lora',
                              fontSize: 17.5,
                              fontWeight: FontWeight.bold,
                              color: widget.yumusakAltin,
                            ),
                          ),
                          Text(
                            Ceviri.sec(
                              dil,
                              tr: 'Samsung / Android & iPhone (iOS) Canlı Önizleme',
                              en: 'Samsung / Android & iPhone (iOS) Live Preview',
                              de: 'Samsung / Android & iPhone (iOS) Live-Vorschau',
                              fr: 'Aperçu en direct Samsung / Android & iPhone (iOS)',
                            ),
                            style: TextStyle(color: widget.ikincilYazi, fontSize: 11.5),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: Icon(Icons.close_rounded, color: widget.ikincilYazi),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // PLATFORM SEÇİCİ (SAMSUNG vs iPHONE)
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: widget.kartRengi,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: widget.vurguAltin.withValues(alpha: 0.35)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() => _onizlemePlatformIndex = 0);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            decoration: BoxDecoration(
                              color: _onizlemePlatformIndex == 0 ? widget.vurguAltin : Colors.transparent,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.phone_android_rounded,
                                  size: 16,
                                  color: _onizlemePlatformIndex == 0 ? widget.arkaPlan : widget.yaziRengi,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Samsung / Android',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: _onizlemePlatformIndex == 0 ? widget.arkaPlan : widget.yaziRengi,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: GestureDetector(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() => _onizlemePlatformIndex = 1);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            decoration: BoxDecoration(
                              color: _onizlemePlatformIndex == 1 ? widget.vurguAltin : Colors.transparent,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.phone_iphone_rounded,
                                  size: 16,
                                  color: _onizlemePlatformIndex == 1 ? widget.arkaPlan : widget.yaziRengi,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'iPhone (iOS WidgetKit)',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: _onizlemePlatformIndex == 1 ? widget.arkaPlan : widget.yaziRengi,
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
                const SizedBox(height: 14),

                // 5 WİDGET TÜRÜ SEÇİM ÇUBUĞU (KAYDIRILABİLİR CHİPLER)
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (int i = 0; i < widgetBasliklari.length; i++) ...[
                        GestureDetector(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() => _seciliWidgetTipi = i);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                            decoration: BoxDecoration(
                              color: _seciliWidgetTipi == i
                                  ? widget.vurguAltin.withValues(alpha: 0.22)
                                  : widget.kartRengi,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: _seciliWidgetTipi == i
                                    ? widget.vurguAltin
                                    : widget.vurguAltin.withValues(alpha: 0.25),
                                width: _seciliWidgetTipi == i ? 1.5 : 1.0,
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  widgetBasliklari[i]['ikon'] as IconData,
                                  size: 15,
                                  color: _seciliWidgetTipi == i ? widget.vurguAltin : widget.ikincilYazi,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  widgetBasliklari[i]['ad'] as String,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: _seciliWidgetTipi == i ? FontWeight.bold : FontWeight.w500,
                                    color: _seciliWidgetTipi == i ? widget.yumusakAltin : widget.yaziRengi,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // SEÇİLİ WİDGETIN CANLI ÖNİZLEMESİ
                _widgetCanliOnizlemeKarti(
                  tip: _seciliWidgetTipi,
                  v: v,
                  ayet: ayet,
                  hadis: hadis,
                  zikir: zikir,
                ),
                const SizedBox(height: 12),

                // WİDGET İŞLEM BUTONLARI (ANA EKRANA EKLE + DEĞİŞTİR)
                Row(
                  children: [
                    if (!kIsWeb) ...[
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(color: widget.vurguAltin),
                            foregroundColor: widget.vurguAltin,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          onPressed: () => _anaEkranaSabitleTiklandi(_seciliWidgetTipi),
                          icon: const Icon(Icons.add_to_home_screen_rounded, size: 18),
                          label: Text(
                            Ceviri.sec(
                              dil,
                              tr: 'Bu Widget’ı Ekle',
                              en: 'Add to Home Screen',
                              de: 'Zum Startbildschirm hinzufügen',
                              fr: 'Ajouter à l’écran d’accueil',
                            ),
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                    ],
                    if (_seciliWidgetTipi == 0 || _seciliWidgetTipi == 1) ...[
                      IconButton(
                        tooltip: Ceviri.sec(
                          dil,
                          tr: 'Sonraki Ayet / Hadis',
                          en: 'Next Verse / Hadith',
                          de: 'Nächster Vers / Hadith',
                          fr: 'Verset / Hadith suivant',
                        ),
                        style: IconButton.styleFrom(
                          backgroundColor: widget.kartRengi,
                          side: BorderSide(color: widget.vurguAltin.withValues(alpha: 0.3)),
                        ),
                        onPressed: () {
                          final yeni = _ayar.copyWith(
                            seciliIndeksOffset: _ayar.seciliIndeksOffset + 1,
                          );
                          _simdiSenkronizeEt(yeniAyar: yeni, bildirimGoster: false);
                        },
                        icon: Icon(Icons.refresh_rounded, color: widget.vurguAltin),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 18),

                // WİDGET VERİLERİNİ ŞİMDİ GÜNCELLE (SENKRONİZE ET)
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: widget.vurguAltin,
                    foregroundColor: widget.arkaPlan,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: _guncelleniyor ? null : () => _simdiSenkronizeEt(),
                  icon: _guncelleniyor
                      ? SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: widget.arkaPlan),
                        )
                      : const Icon(Icons.sync_rounded, size: 20),
                  label: Text(
                    Ceviri.sec(
                      dil,
                      tr: '8 Widget’ı Şimdi Senkronize Et',
                      en: 'Sync All 8 Widgets Now',
                      de: 'Alle 8 Widgets jetzt synchronisieren',
                      fr: 'Synchroniser les 8 Widgets maintenant',
                    ),
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                ),
                const SizedBox(height: 16),

                // TÜM 8 WİDGETIN ÖZET LİSTESİ
                Text(
                  Ceviri.sec(
                    dil,
                    tr: 'Kullanılabilir 8 Widget Türü:',
                    en: 'All 8 Available Widgets:',
                    de: 'Alle 8 verfügbaren Widgets:',
                    fr: 'Les 8 types de widgets disponibles :',
                  ),
                  style: TextStyle(
                    color: widget.yumusakAltin,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                _widgetBilgiSatiri(
                  widgetBasliklari[0]['ad'] as String,
                  Ceviri.sec(
                    dil,
                    tr: 'Günün Kur’an ayetini Arapça metni, meali ve suresiyle ana ekranda gösterir.',
                    en: 'Displays the daily Qur’an verse with Arabic text, translation and Surah.',
                    de: 'Zeigt den täglichen Koranvers mit arabischem Text, Übersetzung und Sure an.',
                    fr: 'Affiche le verset du jour avec le texte arabe, la traduction et la sourate.',
                  ),
                  Icons.menu_book_rounded,
                  0,
                ),
                _widgetBilgiSatiri(
                  widgetBasliklari[1]['ad'] as String,
                  Ceviri.sec(
                    dil,
                    tr: 'Buhârî ve Müslim kaynaklı sahih hadis-i şerifi ve hikmetini gösterir.',
                    en: 'Displays authentic Sahih Hadith from Bukhari and Muslim.',
                    de: 'Zeigt authentische Sahih-Hadithe aus Buchari und Muslim.',
                    fr: 'Affiche des hadiths authentiques de Boukhari et Mouslim.',
                  ),
                  Icons.verified_rounded,
                  1,
                ),
                _widgetBilgiSatiri(
                  widgetBasliklari[2]['ad'] as String,
                  Ceviri.sec(
                    dil,
                    tr: 'Sıradaki vakti ve kalan süreyi büyük harflerle canlı geri sayımla gösterir.',
                    en: 'Shows the next prayer time and live countdown in large font.',
                    de: 'Zeigt die nächste Gebetszeit und den Live-Countdown groß an.',
                    fr: 'Affiche la prochaine prière et le compte à rebours en grand format.',
                  ),
                  Icons.hourglass_top_rounded,
                  2,
                ),
                _widgetBilgiSatiri(
                  widgetBasliklari[3]['ad'] as String,
                  Ceviri.sec(
                    dil,
                    tr: 'İmsak, Güneş, Öğle, İkindi, Akşam ve Yatsı vakitlerini tam liste sunar.',
                    en: 'Shows all 6 daily prayer times in a full table.',
                    de: 'Zeigt alle 6 täglichen Gebetszeiten in einer Übersicht.',
                    fr: 'Affiche les 6 horaires de prière quotidiens dans un tableau complet.',
                  ),
                  Icons.mosque_rounded,
                  3,
                ),
                _widgetBilgiSatiri(
                  widgetBasliklari[4]['ad'] as String,
                  Ceviri.sec(
                    dil,
                    tr: 'Günün tesbihatını, Arapça zikrini ve Zikirmatik sayacını ekranda tutar.',
                    en: 'Keeps the daily dhikr, Arabic text, and Tasbih counter on screen.',
                    de: 'Zeigt das tägliche Dhikr, den arabischen Text und den Tasbih-Zähler.',
                    fr: 'Garde le dhikr quotidien, le texte arabe et le compteur Tasbih à l’écran.',
                  ),
                  Icons.touch_app_rounded,
                  4,
                ),
                _widgetBilgiSatiri(
                  widgetBasliklari[5]['ad'] as String,
                  Ceviri.sec(
                    dil,
                    tr: 'Üstte sıradaki namaz vakti ve canlı geri sayım, altta günün kısa ayetini tek kutuda birleştirir.',
                    en: 'Combines next prayer countdown on top with the daily short verse below.',
                    de: 'Kombiniert Gebetscountdown oben und kurzen Tagesvers unten.',
                    fr: 'Combine le compte à rebours en haut et le verset du jour en bas.',
                  ),
                  Icons.view_agenda_rounded,
                  5,
                ),
                _widgetBilgiSatiri(
                  widgetBasliklari[6]['ad'] as String,
                  Ceviri.sec(
                    dil,
                    tr: 'Tek satırda (2x1) çok az yer kaplayan sade sıradaki vakit ve canlı geri sayım.',
                    en: 'Ultra-compact 2x1 single-row next prayer and live countdown.',
                    de: 'Kompaktes 2x1-Widget mit Gebetszeit und Live-Countdown.',
                    fr: 'Widget compact 2x1 avec la prochaine prière et le compte à rebours.',
                  ),
                  Icons.short_text_rounded,
                  6,
                ),
                _widgetBilgiSatiri(
                  widgetBasliklari[7]['ad'] as String,
                  Ceviri.sec(
                    dil,
                    tr: 'Kare (2x2) sade tasarımda şehir, sıradaki vakit ve canlı geri sayım.',
                    en: 'Minimalist 2x2 square tile with city, next prayer, and live countdown.',
                    de: 'Schlichtes 2x2-Quadrat-Widget mit Stadt, Gebetszeit und Countdown.',
                    fr: 'Widget carré 2x2 épuré avec ville, prochaine prière et compte à rebours.',
                  ),
                  Icons.crop_square_rounded,
                  7,
                ),
                const SizedBox(height: 14),

                // NASIL EKLENİR BİLGİLENDİRME
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: widget.kartRengi,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: widget.vurguAltin.withValues(alpha: 0.28)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.info_outline_rounded, color: widget.vurguAltin, size: 17),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Text(
                              Ceviri.sec(
                                dil,
                                tr: 'Telefonunuzun Ekranına Nasıl Eklenir?',
                                en: 'How to Add to Your Phone Screen?',
                                de: 'Wie fügt man es zum Bildschirm hinzu?',
                                fr: 'Comment l’ajouter à l’écran de votre téléphone ?',
                              ),
                              style: TextStyle(
                                color: widget.yumusakAltin,
                                fontWeight: FontWeight.bold,
                                fontSize: 12.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        Ceviri.sec(
                          dil,
                          tr: '• Samsung / Android: Ana ekranda boş bir yere basılı tutun ➔ "Widget’lar"a dokunun ➔ "Vakt-i Beraat" altındaki 8 widget’tan dilediğinizi ekranınıza sürükleyin.\n'
                              '• iPhone (iOS): Ana ekrana veya Kilit Ekranına basılı tutun ➔ "+" / "Özelleştir" butonuna dokunup "Vakt-i Beraat" widget’ını seçin.',
                          en: '• Samsung / Android: Long-press an empty area on the home screen ➔ tap "Widgets" ➔ drag any of the 8 widgets under "Vakt-i Beraat".\n'
                              '• iPhone (iOS): Long-press the Home or Lock Screen ➔ tap "+" / "Customize" and select "Vakt-i Beraat".',
                          de: '• Samsung / Android: Halten Sie eine freie Stelle auf dem Startbildschirm gedrückt ➔ tippen Sie auf „Widgets“ ➔ ziehen Sie eines der 8 Widgets unter „Vakt-i Beraat“.\n'
                              '• iPhone (iOS): Halten Sie den Start- oder Sperrbildschirm gedrückt ➔ tippen Sie auf „+“ / „Anpassen“ und wählen Sie „Vakt-i Beraat“.',
                          fr: '• Samsung / Android : Appuyez longuement sur un espace vide de l’écran d’accueil ➔ appuyez sur « Widgets » ➔ faites glisser l’un des 8 widgets sous « Vakt-i Beraat ».\n'
                              '• iPhone (iOS) : Appuyez longuement sur l’écran d’accueil ou verrouillé ➔ appuyez sur « + » / « Personnaliser » et choisissez « Vakt-i Beraat ».',
                        ),
                        style: TextStyle(
                          color: widget.ikincilYazi,
                          fontSize: 11.5,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _widgetBilgiSatiri(String baslik, String aciklama, IconData ikon, int tipIndex) {
    final secili = _seciliWidgetTipi == tipIndex;
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() => _seciliWidgetTipi = tipIndex);
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: secili ? widget.vurguAltin.withValues(alpha: 0.14) : widget.kartRengi,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: secili ? widget.vurguAltin : widget.vurguAltin.withValues(alpha: 0.18),
            width: secili ? 1.4 : 0.8,
          ),
        ),
        child: Row(
          children: [
            Icon(ikon, color: widget.vurguAltin, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    baslik,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12.5,
                      color: widget.yaziRengi,
                    ),
                  ),
                  Text(
                    aciklama,
                    style: TextStyle(fontSize: 11, color: widget.ikincilYazi),
                  ),
                ],
              ),
            ),
            if (secili)
              Icon(Icons.check_circle_rounded, color: widget.vurguAltin, size: 18),
          ],
        ),
      ),
    );
  }

  Widget _widgetCanliOnizlemeKarti({
    required int tip,
    required CanliNamazVakitleriModel v,
    required ({String baslik, String arapca, String meal, String kaynak}) ayet,
    required ({String baslik, String arapca, String meal, String kaynak}) hadis,
    required ({String arapca, String okunus, String anlam, String sayac}) zikir,
  }) {
    final dil = widget.dil;
    final imsakEtiket = Ceviri.m(dil, 'imsak');
    final gunesEtiket = Ceviri.m(dil, 'gunes');
    final ogleEtiket = Ceviri.m(dil, 'ogle');
    final ikindiEtiket = Ceviri.m(dil, 'ikindi');
    final aksamEtiket = Ceviri.m(dil, 'aksam');
    final yatsiEtiket = Ceviri.m(dil, 'yatsi');

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF0E2C20),
            Color(0xFF0A2017),
            Color(0xFF06140E),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFD9B650), width: 1.4),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: () {
        switch (tip) {
          // 0: GÜNÜN AYETİ
          case 0:
            return Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        ayet.baslik,
                        style: const TextStyle(
                          color: Color(0xFFD9B650),
                          fontWeight: FontWeight.bold,
                          fontSize: 11.5,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFFD9B650).withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        ayet.kaynak,
                        style: const TextStyle(
                          color: Color(0xFFF2E2B6),
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  ayet.arapca,
                  textAlign: TextAlign.center,
                  textDirection: TextDirection.rtl,
                  maxLines: 2,
                  style: const TextStyle(
                    fontFamily: 'Amiri',
                    color: Color(0xFFF2E2B6),
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  ayet.meal,
                  textAlign: TextAlign.center,
                  maxLines: 3,
                  style: const TextStyle(
                    fontFamily: 'Lora',
                    color: Colors.white,
                    fontSize: 12,
                    height: 1.35,
                  ),
                ),
              ],
            );

          // 1: GÜNÜN HADİSİ
          case 1:
            return Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        hadis.baslik,
                        style: const TextStyle(
                          color: Color(0xFFD9B650),
                          fontWeight: FontWeight.bold,
                          fontSize: 11.5,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFFD9B650).withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        hadis.kaynak,
                        style: const TextStyle(
                          color: Color(0xFFF2E2B6),
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  hadis.arapca,
                  textAlign: TextAlign.center,
                  textDirection: TextDirection.rtl,
                  maxLines: 2,
                  style: const TextStyle(
                    fontFamily: 'Amiri',
                    color: Color(0xFFF2E2B6),
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  hadis.meal,
                  textAlign: TextAlign.center,
                  maxLines: 3,
                  style: const TextStyle(
                    fontFamily: 'Lora',
                    color: Colors.white,
                    fontSize: 12,
                    height: 1.35,
                  ),
                ),
              ],
            );

          // 2: SIRADAKİ NAMAZ
          case 2:
            return Column(
              children: [
                Text(
                  'Vakt-i Beraat • ${v.konumAdi}',
                  style: const TextStyle(
                    color: Color(0xFFD9B650),
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  Ceviri.sec(
                    dil,
                    tr: 'Sıradaki: ${widget.siradakiVakitAdi} Vakti',
                    en: 'Next: ${widget.siradakiVakitAdi}',
                    de: 'Nächstes: ${widget.siradakiVakitAdi}',
                    fr: 'Suivante : ${widget.siradakiVakitAdi}',
                  ),
                  style: const TextStyle(
                    color: Color(0xFFF2E2B6),
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  widget.kalanSureMetni,
                  style: const TextStyle(
                    fontFamily: 'Lora',
                    color: Color(0xFFD4AF37),
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  Ceviri.sec(
                    dil,
                    tr: 'Kalan Süre • Diyanet',
                    en: 'Remaining Time • Diyanet',
                    de: 'Verbleibende Zeit • Diyanet',
                    fr: 'Temps restant • Diyanet',
                  ),
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 11),
                ),
              ],
            );

          // 3: 6 VAKİT ÇİZELGESİ
          case 3:
            return Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Vakt-i Beraat • ${v.konumAdi}',
                            style: const TextStyle(
                              color: Color(0xFFF2E2B6),
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                          Text(
                            dil == 'TR' ? v.hicriTarihTr : v.hicriTarihEn,
                            style: const TextStyle(
                              color: Color(0xFFB7D4C5),
                              fontSize: 10.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: const Color(0xFFD9B650).withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFD9B650).withValues(alpha: 0.55)),
                      ),
                      child: Column(
                        children: [
                          Text(
                            widget.siradakiVakitAdi,
                            style: const TextStyle(
                              color: Color(0xFFD9B650),
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            widget.kalanSureMetni,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _widgetVakitSutun(
                      imsakEtiket,
                      v.imsak,
                      widget.siradakiVakitAdi == imsakEtiket || widget.siradakiVakitAdi == 'İmsak',
                    ),
                    _widgetVakitSutun(
                      gunesEtiket,
                      v.gunes,
                      widget.siradakiVakitAdi == gunesEtiket || widget.siradakiVakitAdi == 'Güneş',
                    ),
                    _widgetVakitSutun(
                      ogleEtiket,
                      v.ogle,
                      widget.siradakiVakitAdi == ogleEtiket || widget.siradakiVakitAdi == 'Öğle',
                    ),
                    _widgetVakitSutun(
                      ikindiEtiket,
                      v.ikindi,
                      widget.siradakiVakitAdi == ikindiEtiket || widget.siradakiVakitAdi == 'İkindi',
                    ),
                    _widgetVakitSutun(
                      aksamEtiket,
                      v.aksam,
                      widget.siradakiVakitAdi == aksamEtiket || widget.siradakiVakitAdi == 'Akşam',
                    ),
                    _widgetVakitSutun(
                      yatsiEtiket,
                      v.yatsi,
                      widget.siradakiVakitAdi == yatsiEtiket || widget.siradakiVakitAdi == 'Yatsı',
                    ),
                  ],
                ),
              ],
            );

          // 5: KOMPAKT KARMA (NAMAZ VAKTİ + GÜNÜN AYETİ)
          case 5:
            final canliKarma = VaktiHuzurWidgetServisi.siradakiVakitVeKalanHesapla(v, dil);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${v.konumAdi} • ${Ceviri.sec(dil, tr: "Şu an", en: "Now")}: ${canliKarma.mevcutAd}',
                            style: const TextStyle(color: Color(0xFFB7D4C5), fontSize: 10),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            '${canliKarma.ad} • ${canliKarma.saat}',
                            style: const TextStyle(
                              color: Color(0xFFF2E2B6),
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: const Color(0xFFD9B650).withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFD9B650).withValues(alpha: 0.6)),
                      ),
                      child: Text(
                        widget.kalanSureMetni,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Divider(
                    height: 1,
                    color: const Color(0xFFD9B650).withValues(alpha: 0.3),
                  ),
                ),
                Text(
                  ayet.meal,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Lora',
                    color: Colors.white,
                    fontSize: 11.5,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  ayet.kaynak,
                  textAlign: TextAlign.end,
                  style: const TextStyle(
                    color: Color(0xFFD9B650),
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            );

          // 6: MİNİ VAKİT (2x1)
          case 6:
            final canli21 = VaktiHuzurWidgetServisi.siradakiVakitVeKalanHesapla(v, dil);
            return Center(
              child: Container(
                width: 220,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFF0A2218),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFD9B650).withValues(alpha: 0.7)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            canli21.ad,
                            style: const TextStyle(
                              color: Color(0xFFF2E2B6),
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            canli21.saat,
                            style: const TextStyle(
                              color: Color(0xFFB7D4C5),
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      widget.kalanSureMetni,
                      style: const TextStyle(
                        color: Color(0xFFD9B650),
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
            );

          // 7: MİNİ VAKİT (2x2)
          case 7:
            final canli22 = VaktiHuzurWidgetServisi.siradakiVakitVeKalanHesapla(v, dil);
            return Center(
              child: Container(
                width: 172,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF0A2218),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFD9B650).withValues(alpha: 0.7)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      v.konumAdi.split('/').first.trim(),
                      style: const TextStyle(
                        color: Color(0xFFB7D4C5),
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${canli22.ad} • ${canli22.saat}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.kalanSureMetni,
                      style: const TextStyle(
                        color: Color(0xFFD9B650),
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFFD9B650).withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${Ceviri.sec(dil, tr: "Şu an", en: "Now")}: ${canli22.mevcutAd}',
                        style: const TextStyle(
                          color: Color(0xFFF2E2B6),
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );

          // 4: GÜNLÜK ZİKİR
          case 4:
          default:
            return Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        Ceviri.sec(
                          dil,
                          tr: 'Vakt-i Beraat • Günlük Zikir',
                          en: 'Vakt-i Beraat • Daily Dhikr',
                          de: 'Vakt-i Beraat • Tägliches Dhikr',
                          fr: 'Vakt-i Beraat • Dhikr Quotidien',
                        ),
                        style: const TextStyle(
                          color: Color(0xFFD9B650),
                          fontWeight: FontWeight.bold,
                          fontSize: 11.5,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFFD9B650).withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        zikir.sayac,
                        style: const TextStyle(
                          color: Color(0xFFF2E2B6),
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  zikir.arapca,
                  textAlign: TextAlign.center,
                  textDirection: TextDirection.rtl,
                  style: const TextStyle(
                    fontFamily: 'Amiri',
                    color: Color(0xFFF2E2B6),
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  zikir.okunus,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFFD4AF37),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  zikir.anlam,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: 'Lora',
                    color: Colors.white,
                    fontSize: 11.5,
                  ),
                ),
              ],
            );
        }
      }(),
    );
  }

  Widget _widgetVakitSutun(String ad, String saat, bool aktifMi) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: aktifMi
          ? BoxDecoration(
              color: const Color(0xFFD9B650).withValues(alpha: 0.22),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFD9B650), width: 0.9),
            )
          : null,
      child: Column(
        children: [
          Text(
            ad,
            style: TextStyle(
              color: aktifMi ? const Color(0xFFD9B650) : const Color(0xFFB7D4C5),
              fontSize: 10,
              fontWeight: aktifMi ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            saat,
            style: TextStyle(
              color: aktifMi ? Colors.white : const Color(0xFFF2E2B6),
              fontSize: 11.5,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
