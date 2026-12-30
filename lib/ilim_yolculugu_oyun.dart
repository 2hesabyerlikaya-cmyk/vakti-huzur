import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'mini_oyunlar_ekrani.dart';
import 'translations_and_logo.dart';
import 'web_shim_io.dart' if (dart.library.js_interop) 'package:web/web.dart' as web;

// ============================================================================
// İLİM YOLCULUĞU — 6 KADEMELİ RÜTBE, GÜNLÜK SERİ (STREAK) VE ZORLUK SİSTEMİ
// ============================================================================

class IlimRutbeModel {
  final int seviye; // 1..6
  final String adTr;
  final String adEn;
  final int baslangicGun;
  final int? bitisGun; // Allâme (6. seviye) için null (51+ sonsuz)
  final String konuOzetiTr;
  final String konuOzetiEn;
  final String zorlukEtiketiTr;
  final String zorlukEtiketiEn;
  final IconData ikon;
  final Color renk;

  const IlimRutbeModel({
    required this.seviye,
    required this.adTr,
    required this.adEn,
    required this.baslangicGun,
    required this.bitisGun,
    required this.konuOzetiTr,
    required this.konuOzetiEn,
    required this.zorlukEtiketiTr,
    required this.zorlukEtiketiEn,
    required this.ikon,
    required this.renk,
  });

  String ad(String dil) => dil == 'EN' ? adEn : adTr;
  String konuOzeti(String dil) => dil == 'EN' ? konuOzetiEn : konuOzetiTr;
  String zorlukEtiketi(String dil) => dil == 'EN' ? zorlukEtiketiEn : zorlukEtiketiTr;
  String gunAraligi(String dil) {
    if (bitisGun == null) {
      return dil == 'EN' ? 'Day $baslangicGun+' : '$baslangicGun. Gün ve üzeri';
    }
    return dil == 'EN' ? 'Days $baslangicGun–$bitisGun' : '$baslangicGun–$bitisGun. Gün';
  }
}

const List<IlimRutbeModel> kIlimRutbeleri = [
  IlimRutbeModel(
    seviye: 1,
    adTr: 'Talebe',
    adEn: 'Seeker (Talebe)',
    baslangicGun: 1,
    bitisGun: 10,
    konuOzetiTr: 'Temel İslami bilgiler (İslam’ın şartları, namaz, temel kavramlar)',
    konuOzetiEn: 'Core Islamic foundations (Pillars of Islam, prayer, basics)',
    zorlukEtiketiTr: 'Temel Seviye',
    zorlukEtiketiEn: 'Beginner',
    ikon: Icons.menu_book_rounded,
    renk: Color(0xFF4CAF50),
  ),
  IlimRutbeModel(
    seviye: 2,
    adTr: 'Müdavim',
    adEn: 'Devoted (Müdavim)',
    baslangicGun: 11,
    bitisGun: 20,
    konuOzetiTr: 'Orta seviye (Peygamberler tarihi, temel fıkıh)',
    konuOzetiEn: 'Intermediate (Stories of Prophets, essential fiqh)',
    zorlukEtiketiTr: 'Orta Seviye',
    zorlukEtiketiEn: 'Intermediate',
    ikon: Icons.auto_stories_rounded,
    renk: Color(0xFF26A69A),
  ),
  IlimRutbeModel(
    seviye: 3,
    adTr: 'Kâşif',
    adEn: 'Explorer (Kâşif)',
    baslangicGun: 21,
    bitisGun: 30,
    konuOzetiTr: 'Orta-ileri (Kur’an sureleri, sahabe hayatı)',
    konuOzetiEn: 'Upper-Intermediate (Qur’an surahs, Companions)',
    zorlukEtiketiTr: 'Orta-İleri',
    zorlukEtiketiEn: 'Upper-Int.',
    ikon: Icons.explore_rounded,
    renk: Color(0xFF42A5F5),
  ),
  IlimRutbeModel(
    seviye: 4,
    adTr: 'Müderris',
    adEn: 'Instructor (Müderris)',
    baslangicGun: 31,
    bitisGun: 40,
    konuOzetiTr: 'İleri (Ayet-hadis bilgisi, İslam tarihi)',
    konuOzetiEn: 'Advanced (Verses, hadith sciences, Islamic history)',
    zorlukEtiketiTr: 'İleri Seviye',
    zorlukEtiketiEn: 'Advanced',
    ikon: Icons.school_rounded,
    renk: Color(0xFFAB47BC),
  ),
  IlimRutbeModel(
    seviye: 5,
    adTr: 'Âlim',
    adEn: 'Scholar (Âlim)',
    baslangicGun: 41,
    bitisGun: 50,
    konuOzetiTr: 'Zor (Detaylı fıkıh, siyer ve tefsir soruları)',
    konuOzetiEn: 'Hard (Detailed fiqh, seerah, and tafsir)',
    zorlukEtiketiTr: 'Zor Seviye',
    zorlukEtiketiEn: 'Hard',
    ikon: Icons.workspace_premium_rounded,
    renk: Color(0xFFFF7043),
  ),
  IlimRutbeModel(
    seviye: 6,
    adTr: 'Allâme',
    adEn: 'Grand Scholar (Allâme)',
    baslangicGun: 51,
    bitisGun: null,
    konuOzetiTr: 'Uzman seviyesi + karışık zor sorular (Sonsuz yolculuk)',
    konuOzetiEn: 'Expert level + mixed hard questions (Endless journey)',
    zorlukEtiketiTr: 'Uzman • Sonsuz',
    zorlukEtiketiEn: 'Expert • Endless',
    ikon: Icons.emoji_events_rounded,
    renk: Color(0xFFD4AF37),
  ),
];

class IlimSoruModel {
  final int id;
  final int seviye; // 1..6
  final String konuTr;
  final String soruTr;
  final List<String> seceneklerTr;
  final int dogruIndex;
  final String aciklamaTr;

  const IlimSoruModel({
    required this.id,
    required this.seviye,
    required this.konuTr,
    required this.soruTr,
    required this.seceneklerTr,
    required this.dogruIndex,
    required this.aciklamaTr,
  });

  IlimSoruModel karistir({int? seed}) {
    final indeksler = [0, 1, 2, 3];
    final rng = seed != null ? math.Random(seed) : math.Random();
    indeksler.shuffle(rng);
    return IlimSoruModel(
      id: id,
      seviye: seviye,
      konuTr: konuTr,
      soruTr: soruTr,
      seceneklerTr: indeksler.map((i) => seceneklerTr[i]).toList(),
      dogruIndex: indeksler.indexOf(dogruIndex),
      aciklamaTr: aciklamaTr,
    );
  }
}

/// 6 Seviyeli İlim Yolculuğu Soru Havuzu (Her kademede 12 özgün soru = 72 soru)
const List<IlimSoruModel> kIlimYolculuguSorulari = [
  // ================= SEVİYE 1: TALEBE (1–10. Gün — Temel İslami Bilgiler) =================
  IlimSoruModel(
    id: 101,
    seviye: 1,
    konuTr: 'İslam’ın Şartları',
    soruTr: 'İslam’ın beş şartından ilki ve dine girişin anahtarı hangisidir?',
    seceneklerTr: ['Kelime-i Şehadet getirmek', 'Zekât vermek', 'Hacca gitmek', 'Oruç tutmak'],
    dogruIndex: 0,
    aciklamaTr: 'İslam’ın beş şartı sırasıyla Kelime-i Şehadet, Namaz, Oruç, Zekât ve Hac’tır.',
  ),
  IlimSoruModel(
    id: 102,
    seviye: 1,
    konuTr: 'Namaz Bilgisi',
    soruTr: 'Sabah namazı toplam kaç rekâttır?',
    seceneklerTr: ['4 rekât (2 sünnet, 2 farz)', '2 rekât (sadece farz)', '6 rekât (4 sünnet, 2 farz)', '5 rekât (3 sünnet, 2 farz)'],
    dogruIndex: 0,
    aciklamaTr: 'Sabah namazı önce 2 rekât müekked sünnet, ardından 2 rekât farz olmak üzere toplam 4 rekâttır.',
  ),
  IlimSoruModel(
    id: 103,
    seviye: 1,
    konuTr: 'Abdest',
    soruTr: 'Kur’an-ı Kerim’e göre (Mâide 5/6) abdestin farzları kaç tanedir?',
    seceneklerTr: ['4', '3', '6', '5'],
    dogruIndex: 0,
    aciklamaTr: 'Abdestin farzları dörttür: Yüzü yıkamak, kolları dirseklerle yıkamak, başı meshetmek ve ayakları topuklarla yıkamak.',
  ),
  IlimSoruModel(
    id: 104,
    seviye: 1,
    konuTr: 'İmanın Şartları',
    soruTr: 'Aşağıdakilerden hangisi İmanın 6 şartından biri değildir?',
    seceneklerTr: ['Zekât vermek', 'Meleklere iman', 'Kitaplara iman', 'Kadere iman'],
    dogruIndex: 0,
    aciklamaTr: 'Zekât vermek İslam’ın şartlarındandır. İmanın şartları Allah’a, meleklere, kitaplara, peygamberlere, ahirete ve kadere imandır.',
  ),
  IlimSoruModel(
    id: 105,
    seviye: 1,
    konuTr: 'Temel Kavramlar',
    soruTr: 'Peygamber Efendimiz’in (s.a.v.) söz, fiil ve onaylarına ne ad verilir?',
    seceneklerTr: ['Sünnet / Hadis', 'İcma', 'Kıyas', 'Tefsir'],
    dogruIndex: 0,
    aciklamaTr: 'Hz. Peygamber’in (s.a.v.) sözlerine, davranışlarına ve sahabeyi görüp onaylamasına sünnet/hadis denir.',
  ),
  IlimSoruModel(
    id: 106,
    seviye: 1,
    konuTr: 'Namaz Bilgisi',
    soruTr: 'Namazda ayakta durma rüknüne ne ad verilir?',
    seceneklerTr: ['Kıyam', 'Kıraat', 'Rükû', 'Secde'],
    dogruIndex: 0,
    aciklamaTr: 'Kıyam namazda ayakta durmak, kıraat ise ayaktayken Kur’an okumaktır.',
  ),
  IlimSoruModel(
    id: 107,
    seviye: 1,
    konuTr: 'Temel Kavramlar',
    soruTr: 'Namazda başlama tekbiri olan “Allahu Ekber” sözüne ne denir?',
    seceneklerTr: ['İftitah tekbiri', 'Teşrik tekbiri', 'Kâmet', 'Salavat'],
    dogruIndex: 0,
    aciklamaTr: 'Namaza başlarken alınan ilk tekbire iftitah (tahrime) tekbiri denir ve namazın farzlarındandır.',
  ),
  IlimSoruModel(
    id: 108,
    seviye: 1,
    konuTr: 'Dört Büyük Kitap',
    soruTr: 'Hz. Dâvûd’a (a.s.) indirilen ilahi kitap hangisidir?',
    seceneklerTr: ['Zebûr', 'Tevrat', 'İncil', 'Kur’an-ı Kerim'],
    dogruIndex: 0,
    aciklamaTr: 'Tevrat Hz. Mûsâ’ya, Zebûr Hz. Dâvûd’a, İncil Hz. Îsâ’ya ve Kur’an-ı Kerim Hz. Muhammed’e (s.a.v.) indirilmiştir.',
  ),
  IlimSoruModel(
    id: 109,
    seviye: 1,
    konuTr: 'Namaz Bilgisi',
    soruTr: 'Beş vakit namaz arasında farzı 3 rekât olan tek namaz hangisidir?',
    seceneklerTr: ['Akşam namazı', 'Sabah namazı', 'İkindi namazı', 'Yatsı namazı'],
    dogruIndex: 0,
    aciklamaTr: 'Akşam namazının farzı 3 rekât, sünneti ise 2 rekâttır.',
  ),
  IlimSoruModel(
    id: 110,
    seviye: 1,
    konuTr: 'Temel Kavramlar',
    soruTr: 'Müslümanların namaz kılarken yöneldikleri Kâbe hangi şehirde bulunur?',
    seceneklerTr: ['Mekke', 'Medine', 'Kudüs', 'Taif'],
    dogruIndex: 0,
    aciklamaTr: 'Kâbe-i Muazzama, Mekke’de Mescid-i Harâm’ın merkezinde yer alır.',
  ),
  IlimSoruModel(
    id: 111,
    seviye: 1,
    konuTr: 'İbadet',
    soruTr: 'Ramazan ayında yatsı namazından sonra kılınan 20 rekâtlık sünnet namaz hangisidir?',
    seceneklerTr: ['Teravih namazı', 'Teheccüd namazı', 'Duha namazı', 'Evvâbîn namazı'],
    dogruIndex: 0,
    aciklamaTr: 'Teravih namazı Ramazan ayına mahsus müekked bir sünnet namazdır.',
  ),
  IlimSoruModel(
    id: 112,
    seviye: 1,
    konuTr: 'Temel Kavramlar',
    soruTr: 'Günde 33’er kez okunan tesbihat sırası hangisidir?',
    seceneklerTr: ['Sübhânallah – Elhamdülillâh – Allâhu Ekber', 'Elhamdülillâh – Allâhu Ekber – Sübhânallah', 'Allâhu Ekber – Sübhânallah – Elhamdülillâh', 'Lâ ilâhe illallah – Estağfirullah – Amin'],
    dogruIndex: 0,
    aciklamaTr: 'Farz namazların ardından 33 Sübhânallah, 33 Elhamdülillâh ve 33 Allâhu Ekber demek Peygamber Efendimiz’in (s.a.v.) tavsiyesidir.',
  ),

  // ================= SEVİYE 2: MÜDAVİM (11–20. Gün — Peygamberler Tarihi & Temel Fıkıh) =================
  IlimSoruModel(
    id: 201,
    seviye: 2,
    konuTr: 'Peygamberler Tarihi',
    soruTr: 'Kâbe’nin temellerini oğlu Hz. İsmâil ile birlikte yükselten peygamber kimdir?',
    seceneklerTr: ['Hz. İbrâhim (a.s.)', 'Hz. Nûh (a.s.)', 'Hz. Mûsâ (a.s.)', 'Hz. Süleyman (a.s.)'],
    dogruIndex: 0,
    aciklamaTr: 'Bakara 127’de bildirildiği üzere Hz. İbrâhim ve oğlu Hz. İsmâil (a.s.) Kâbe’nin temellerini birlikte yükseltmişlerdir.',
  ),
  IlimSoruModel(
    id: 202,
    seviye: 2,
    konuTr: 'Temel Fıkıh',
    soruTr: 'Su bulunmadığında veya suyu kullanmaya engel bir hastalık olduğunda temiz toprakla yapılan temizliğe ne denir?',
    seceneklerTr: ['Teyemmüm', 'Mesh', 'İstinca', 'Gusül'],
    dogruIndex: 0,
    aciklamaTr: 'Teyemmüm, su bulunamadığında veya sağlık açısından kullanılamadığında temiz toprak cinsinden bir şeyle abdest/gusül yerine geçer.',
  ),
  IlimSoruModel(
    id: 203,
    seviye: 2,
    konuTr: 'Peygamberler Tarihi',
    soruTr: 'Balığın karnında “Lâ ilâhe illâ ente sübhâneke...” diyerek dua eden peygamber kimdir?',
    seceneklerTr: ['Hz. Yûnus (a.s.)', 'Hz. Yûsuf (a.s.)', 'Hz. İlyas (a.s.)', 'Hz. Zekeriyyâ (a.s.)'],
    dogruIndex: 0,
    aciklamaTr: 'Enbiyâ Suresi 87. ayette Hz. Yûnus’un (a.s.) karanlıklar içinde yaptığı bu tesbih duasıyla kurtuluşa erdiği anlatılır.',
  ),
  IlimSoruModel(
    id: 204,
    seviye: 2,
    konuTr: 'Temel Fıkıh',
    soruTr: 'Namazda unutularak bir vacibin terk edilmesi veya geciktirilmesi halinde namazın sonunda yapılan secdeye ne denir?',
    seceneklerTr: ['Sehiv secdesi', 'Tilavet secdesi', 'Şükür secdesi', 'Kaza secdesi'],
    dogruIndex: 0,
    aciklamaTr: 'Sehiv (yanılma) secdesi, namaz içinde vaciplerden birinin unutularak terk veya tehir edilmesini telafi eder.',
  ),
  IlimSoruModel(
    id: 205,
    seviye: 2,
    konuTr: 'Peygamberler Tarihi',
    soruTr: 'Rüya tabiri ilmi verilen ve Mısır’da hazine sorumluluğu üstlenen peygamber kimdir?',
    seceneklerTr: ['Hz. Yûsuf (a.s.)', 'Hz. İshak (a.s.)', 'Hz. Hârûn (a.s.)', 'Hz. Şuayb (a.s.)'],
    dogruIndex: 0,
    aciklamaTr: 'Kur’an’da kıssası “Ahsenü’l-Kasas” (kıssaların en güzeli) olarak anılan Hz. Yûsuf (a.s.) Mısır’da kıtlık yıllarını yönetmiştir.',
  ),
  IlimSoruModel(
    id: 206,
    seviye: 2,
    konuTr: 'Temel Fıkıh',
    soruTr: 'Hanefî mezhebine göre seferî (yolcu) sayılabilmek için gidilecek en az mesafe yaklaşık kaç kilometredir?',
    seceneklerTr: ['90 km', '30 km', '150 km', '200 km'],
    dogruIndex: 0,
    aciklamaTr: 'Hanefî mezhebine göre 18 fersah yani yaklaşık 90 km uzaklığa gitmek niyetiyle yola çıkan kimse seferî sayılır ve 4 rekâtlı farzları 2 rekât kılar.',
  ),
  IlimSoruModel(
    id: 207,
    seviye: 2,
    konuTr: 'Peygamberler Tarihi',
    soruTr: 'Kuşların dilini anlayan, rüzgârın emrine verildiği ve cinleri çalıştıran peygamber kimdir?',
    seceneklerTr: ['Hz. Süleyman (a.s.)', 'Hz. Dâvûd (a.s.)', 'Hz. İdris (a.s.)', 'Hz. Sâlih (a.s.)'],
    dogruIndex: 0,
    aciklamaTr: 'Neml Suresi’nde Hz. Süleyman’a (a.s.) kuşların dilinin öğretildiği ve büyük bir mülk verildiği anlatılır.',
  ),
  IlimSoruModel(
    id: 208,
    seviye: 2,
    konuTr: 'Temel Fıkıh',
    soruTr: 'Zekâtta altın için belirlenen nisap (zenginlik ölçüsü) miktarı kaç gramdır?',
    seceneklerTr: ['80,18 gram (20 miskal)', '40 gram', '120 gram', '50 gram'],
    dogruIndex: 0,
    aciklamaTr: 'Temel ihtiyaçları ve borçları dışında 80,18 gram altın (veya karşılığı nakit/ticaret malı) bulunan kimse zekâtla mükelleftir.',
  ),
  IlimSoruModel(
    id: 209,
    seviye: 2,
    konuTr: 'Peygamberler Tarihi',
    soruTr: '“Kelîmullah” (Allah’ın kendisiyle doğrudan konuştuğu peygamber) unvanı kime aittir?',
    seceneklerTr: ['Hz. Mûsâ (a.s.)', 'Hz. İbrâhim (a.s.)', 'Hz. Îsâ (a.s.)', 'Hz. Âdem (a.s.)'],
    dogruIndex: 0,
    aciklamaTr: 'Nisâ 164. ayette Allah’ın Hz. Mûsâ ile gerçekten konuştuğu bildirildiği için ona “Kelîmullah” denir.',
  ),
  IlimSoruModel(
    id: 210,
    seviye: 2,
    konuTr: 'Temel Fıkıh',
    soruTr: 'Ramazan ayının sonuna yetişen ve nisap miktarı mala sahip olan her Müslümanın bayramdan önce vermesi gereken sadakaya ne denir?',
    seceneklerTr: ['Fıtır sadakası (Fitre)', 'Öşür', 'Fidye', 'Kefaret'],
    dogruIndex: 0,
    aciklamaTr: 'Fıtır sadakası (fitre), Ramazan bayramına kavuşmanın şükrü olarak ihtiyaç sahiplerine verilen vacip bir ibadettir.',
  ),
  IlimSoruModel(
    id: 211,
    seviye: 2,
    konuTr: 'Peygamberler Tarihi',
    soruTr: 'Semûd kavmine gönderilen ve mucize olarak kayadan deve çıkan peygamber kimdir?',
    seceneklerTr: ['Hz. Sâlih (a.s.)', 'Hz. Hûd (a.s.)', 'Hz. Şuayb (a.s.)', 'Hz. Lût (a.s.)'],
    dogruIndex: 0,
    aciklamaTr: 'Hz. Sâlih (a.s.) Semûd kavmine gönderilmiş; kavmi kendisine mucize olarak verilen deveyi kestiği için helak olmuştur.',
  ),
  IlimSoruModel(
    id: 212,
    seviye: 2,
    konuTr: 'Temel Fıkıh',
    soruTr: 'Hanefî mezhebine göre Vitir namazının hükmü nedir?',
    seceneklerTr: ['Vacip', 'Farz-ı ayn', 'Nafile', 'Farz-ı kifaye'],
    dogruIndex: 0,
    aciklamaTr: 'Hanefî mezhebine göre Vitir namazı vacip, Şâfiî ve diğer cumhur mezheplere göre kuvvetli müekked sünnettir.',
  ),

  // ================= SEVİYE 3: KÂŞİF (21–30. Gün — Kur'an Sureleri & Sahabe Hayatı) =================
  IlimSoruModel(
    id: 301,
    seviye: 3,
    konuTr: 'Kur’an Sureleri',
    soruTr: 'İçinde iki defa Besmele geçen tek Kur’an suresi hangisidir?',
    seceneklerTr: ['Neml Suresi', 'Bakara Suresi', 'Kehf Suresi', 'Tevbe Suresi'],
    dogruIndex: 0,
    aciklamaTr: 'Neml Suresi başında Besmele ile başlar; ayrıca 30. ayette Hz. Süleyman’ın Belkıs’a yazdığı mektup içinde ikinci bir Besmele yer alır.',
  ),
  IlimSoruModel(
    id: 302,
    seviye: 3,
    konuTr: 'Sahabe Hayatı',
    soruTr: 'İslam’ın ilk müezzini olan ve Habeşistan kökenli sahabi kimdir?',
    seceneklerTr: ['Bilâl-i Habeşî (r.a.)', 'Ammâr b. Yâsir (r.a.)', 'Selmân-ı Fârisî (r.a.)', 'Süheyb-i Rûmî (r.a.)'],
    dogruIndex: 0,
    aciklamaTr: 'Hz. Bilâl (r.a.), Mekke’de büyük işkencelere “Ehad, Ehad” diyerek direnmiş ve Medine’de ilk ezanı okumuştur.',
  ),
  IlimSoruModel(
    id: 303,
    seviye: 3,
    konuTr: 'Kur’an Sureleri',
    soruTr: 'Kur’an-ı Kerim’de doğrudan bir kadının adıyla isimlendirilen tek sure hangisidir?',
    seceneklerTr: ['Meryem Suresi', 'Nisâ Suresi', 'Mücâdele Suresi', 'Mümtehine Suresi'],
    dogruIndex: 0,
    aciklamaTr: 'Meryem Suresi (19. sure), Hz. Îsâ’nın annesi Hz. Meryem’in adını taşır ve Kur’an’da adı açıkça anılan tek kadındır.',
  ),
  IlimSoruModel(
    id: 304,
    seviye: 3,
    konuTr: 'Sahabe Hayatı',
    soruTr: 'Medine’ye ilk İslam öğretmeni (muallim) olarak gönderilen genç sahabi kimdir?',
    seceneklerTr: ['Mus’ab b. Umeyr (r.a.)', 'Muâz b. Cebel (r.a.)', 'Zeyd b. Sâbit (r.a.)', 'Abdullah b. Mes’ûd (r.a.)'],
    dogruIndex: 0,
    aciklamaTr: 'Mus’ab b. Umeyr (r.a.), Birinci Akabe Biatı sonrası Medine’ye öğretmen gönderilmiş ve birçok Medineli’nin Müslüman olmasına vesile olmuştur.',
  ),
  IlimSoruModel(
    id: 305,
    seviye: 3,
    konuTr: 'Kur’an Sureleri',
    soruTr: '“Kur’an’ın Gelini” (Arûsü’l-Kur’an) olarak anılan ve “Rabbinizin hangi nimetlerini yalanlıyorsunuz?” ayetinin 31 kez tekrarlandığı sure hangisidir?',
    seceneklerTr: ['Rahmân Suresi', 'Vâkıa Suresi', 'Mülk Suresi', 'Yâsîn Suresi'],
    dogruIndex: 0,
    aciklamaTr: 'Rahmân Suresi üslubundaki eşsiz ahenk sebebiyle hadislerde “Kur’an’ın gelini” şeklinde nitelendirilmiştir.',
  ),
  IlimSoruModel(
    id: 306,
    seviye: 3,
    konuTr: 'Sahabe Hayatı',
    soruTr: 'Hendek Savaşı’nda Medine’nin etrafına hendek kazılması fikrini öneren sahabi kimdir?',
    seceneklerTr: ['Selmân-ı Fârisî (r.a.)', 'Hâlid b. Velîd (r.a.)', 'Sa’d b. Ebî Vakkas (r.a.)', 'Talha b. Ubeydullah (r.a.)'],
    dogruIndex: 0,
    aciklamaTr: 'Selmân-ı Fârisî (r.a.) İran’da uygulanan savunma hendeği taktiğini önermiş ve Peygamberimiz tarafından kabul görmüştür.',
  ),
  IlimSoruModel(
    id: 307,
    seviye: 3,
    konuTr: 'Kur’an Sureleri',
    soruTr: 'Her ayetinde Allah lafzının (lafzatullah) geçtiği tek Kur’an suresi hangisidir?',
    seceneklerTr: ['Mücâdele Suresi', 'İhlâs Suresi', 'Haşr Suresi', 'Fetih Suresi'],
    dogruIndex: 0,
    aciklamaTr: '58. sure olan Mücâdele Suresi 22 ayetten oluşur ve istisnasız her ayetinde “Allah” lafzı zikredilir.',
  ),
  IlimSoruModel(
    id: 308,
    seviye: 3,
    konuTr: 'Sahabe Hayatı',
    soruTr: '“Seyfullah” (Allah’ın Kılıcı) unvanıyla tanınan ve katıldığı hiçbir savaşta yenilmeyen sahabi kimdir?',
    seceneklerTr: ['Hâlid b. Velîd (r.a.)', 'Hz. Hamza (r.a.)', 'Amr b. Âs (r.a.)', 'Zübeyr b. Avvâm (r.a.)'],
    dogruIndex: 0,
    aciklamaTr: 'Mûte Savaşı’nda İslam ordusunu ustaca kurtarmasının ardından Peygamber Efendimiz (s.a.v.) ona “Seyfullah” unvanını vermiştir.',
  ),
  IlimSoruModel(
    id: 309,
    seviye: 3,
    konuTr: 'Kur’an Sureleri',
    soruTr: 'Kur’an-ı Kerim’de tamamı bir bütün olarak inen ilk sure hangisidir?',
    seceneklerTr: ['Fâtiha Suresi', 'Alak Suresi', 'Kevser Suresi', 'Nasr Suresi'],
    dogruIndex: 0,
    aciklamaTr: 'İlk inen ayetler Alak 1-5 olmakla birlikte, baştan sona eksiksiz olarak tek seferde inen ilk sure Fâtiha Suresi’dir.',
  ),
  IlimSoruModel(
    id: 310,
    seviye: 3,
    konuTr: 'Sahabe Hayatı',
    soruTr: 'Peygamber Efendimiz’in vahiy kâtiplerinin başında gelen ve Kur’an’ın cem edilmesinde komisyon başkanlığı yapan sahabi kimdir?',
    seceneklerTr: ['Zeyd b. Sâbit (r.a.)', 'Übey b. Kâ’b (r.a.)', 'Ebû Hüreyre (r.a.)', 'Enes b. Mâlik (r.a.)'],
    dogruIndex: 0,
    aciklamaTr: 'Zeyd b. Sâbit (r.a.), hem Hz. Ebubekir döneminde Kur’an’ın toplanmasında hem Hz. Osman döneminde çoğaltılmasında başkanlık yapmıştır.',
  ),
  IlimSoruModel(
    id: 311,
    seviye: 3,
    konuTr: 'Kur’an Sureleri',
    soruTr: 'Kur’an-ı Kerim’de adı açıkça zikredilen tek sahabi kimdir?',
    seceneklerTr: ['Zeyd b. Hârise (r.a.)', 'Hz. Ebubekir (r.a.)', 'Hz. Ali (r.a.)', 'Hz. Ömer (r.a.)'],
    dogruIndex: 0,
    aciklamaTr: 'Ahzâb Suresi 37. ayette Zeyd b. Hârise’nin (r.a.) ismi doğrudan zikredilmiştir.',
  ),
  IlimSoruModel(
    id: 312,
    seviye: 3,
    konuTr: 'Sahabe Hayatı',
    soruTr: '“Zinnûreyn” (İki Nur Sahibi) lakabı, Peygamber Efendimiz’in iki kızıyla evlendiği için hangi halifeye verilmiştir?',
    seceneklerTr: ['Hz. Osman (r.a.)', 'Hz. Ömer (r.a.)', 'Hz. Ali (r.a.)', 'Hz. Ebubekir (r.a.)'],
    dogruIndex: 0,
    aciklamaTr: 'Hz. Osman (r.a.) önce Hz. Rukiyye, vefatından sonra da Hz. Ümmü Gülsüm ile evlendiği için “Zinnûreyn” unvanını almıştır.',
  ),

  // ================= SEVİYE 4: MÜDERRİS (31–40. Gün — Ayet-Hadis & İslam Tarihi) =================
  IlimSoruModel(
    id: 401,
    seviye: 4,
    konuTr: 'Hadis İlmi',
    soruTr: 'Kütüb-i Sitte (Altı Temel Hadis Kitabı) içinde yer almayan eser hangisidir?',
    seceneklerTr: ['Müsned (Ahmed b. Hanbel)', 'Sahîh-i Buhârî', 'Sünen-i Tirmizî', 'Sünen-i İbn Mâce'],
    dogruIndex: 0,
    aciklamaTr: 'Kütüb-i Sitte: Buhârî, Müslim, Ebû Dâvûd, Tirmizî, Nesâî ve İbn Mâce’dir. Ahmed b. Hanbel’in Müsned’i Kütüb-i Tis’a (dokuz kitap) içindedir.',
  ),
  IlimSoruModel(
    id: 402,
    seviye: 4,
    konuTr: 'İslam Tarihi',
    soruTr: 'Müşriklerle yapılan ve Kur’an’da “Feth-i Mübîn” (apaçık fetih) olarak nitelenen antlaşma hangisidir?',
    seceneklerTr: ['Hudeybiye Antlaşması', 'Akabe Biatı', 'Medine Vesikası', 'Tebük Antlaşması'],
    dogruIndex: 0,
    aciklamaTr: 'Hicri 6. yılda imzalanan Hudeybiye Antlaşması’nın hemen ardından Fetih Suresi inmiştir.',
  ),
  IlimSoruModel(
    id: 403,
    seviye: 4,
    konuTr: 'Ayet Bilgisi',
    soruTr: 'Kur’an-ı Kerim’in en uzun tek ayeti olan “Müdâyene (Borçlanma) Ayeti” hangi surededir?',
    seceneklerTr: ['Bakara Suresi (282. ayet)', 'Nisâ Suresi (11. ayet)', 'Mâide Suresi (6. ayet)', 'Âl-i İmrân Suresi (190. ayet)'],
    dogruIndex: 0,
    aciklamaTr: 'Bakara Suresi 282. ayet, vadeli borçlanmaların yazıya geçirilmesi ve şahitlendirilmesini düzenleyen en uzun ayettir.',
  ),
  IlimSoruModel(
    id: 404,
    seviye: 4,
    konuTr: 'Hadis İlmi',
    soruTr: 'En fazla hadis rivayet eden (Müksirûn listesinin 1. sırasındaki) sahabi kimdir?',
    seceneklerTr: ['Ebû Hüreyre (r.a.)', 'Abdullah b. Ömer (r.a.)', 'Hz. Âişe (r.a.)', 'Enes b. Mâlik (r.a.)'],
    dogruIndex: 0,
    aciklamaTr: 'Ebû Hüreyre (r.a.) 5374 rivayetle en çok hadis aktaran sahabidir; Suffe ashabından olup ömrünü ilme adamıştır.',
  ),
  IlimSoruModel(
    id: 405,
    seviye: 4,
    konuTr: 'İslam Tarihi',
    soruTr: 'Kudüs’ü 1187 yılında Hıttîn Savaşı’nın ardından Haçlı işgalinden kurtaran komutan kimdir?',
    seceneklerTr: ['Selâhaddîn-i Eyyûbî', 'Nûreddin Mahmud Zengî', 'Sultan Alparslan', 'Târık b. Ziyâd'],
    dogruIndex: 0,
    aciklamaTr: 'Selâhaddîn-i Eyyûbî, 4 Temmuz 1187’de Hıttîn zaferini kazanmış, aynı yıl Ekim ayında Kudüs’ü fethetmiştir.',
  ),
  IlimSoruModel(
    id: 406,
    seviye: 4,
    konuTr: 'Ayet Bilgisi',
    soruTr: '“Allah’a ve Resûlü’ne itaat edin...” mealindeki ayetlerin yanında, Kur’an’da kıblenin Kudüs’ten Kâbe’ye çevrildiğini bildiren ayet hangi surededir?',
    seceneklerTr: ['Bakara Suresi (144. ayet)', 'İsrâ Suresi (1. ayet)', 'Hac Suresi (26. ayet)', 'Âl-i İmrân Suresi (96. ayet)'],
    dogruIndex: 0,
    aciklamaTr: 'Hicretin 2. yılında (Şaban ayında) Bakara 144. ayetin inmesiyle kıble Mescid-i Aksâ’dan Mescid-i Harâm’a çevrilmiştir.',
  ),
  IlimSoruModel(
    id: 407,
    seviye: 4,
    konuTr: 'İslam Tarihi',
    soruTr: 'İslam tarihinde hicri takvimi resmi olarak başlatan ve beytülmâli (devlet hazinesini) kurumsallaştıran halife kimdir?',
    seceneklerTr: ['Hz. Ömer (r.a.)', 'Hz. Ebubekir (r.a.)', 'Hz. Osman (r.a.)', 'Hz. Ali (r.a.)'],
    dogruIndex: 0,
    aciklamaTr: 'Hz. Ömer (r.a.) döneminde istişare sonucu Hicret yılı takvim başlangıcı kabul edilmiş, divan ve adliye teşkilatları kurulmuştur.',
  ),
  IlimSoruModel(
    id: 408,
    seviye: 4,
    konuTr: 'Hadis İlmi',
    soruTr: 'Hem Buhârî hem de Müslim’in Sahîh’lerinde ortak olarak yer alan hadislere ne ad verilir?',
    seceneklerTr: ['Müttefekun Aleyh', 'Mürsel', 'Mevkuf', 'Münkatı'],
    dogruIndex: 0,
    aciklamaTr: 'Sahîhayn olarak anılan Buhârî ve Müslim’in ittifakla rivayet ettiği hadisler “Müttefekun Aleyh” olarak adlandırılır.',
  ),
  IlimSoruModel(
    id: 409,
    seviye: 4,
    konuTr: 'İslam Tarihi',
    soruTr: '711 yılında Cebelitarık Boğazı’nı geçerek Endülüs’ün (İspanya) fethini başlatan İslam komutanı kimdir?',
    seceneklerTr: ['Târık b. Ziyâd', 'Ukbe b. Nâfi', 'Kuteybe b. Müslim', 'Muhammed b. Kâsım'],
    dogruIndex: 0,
    aciklamaTr: 'Târık b. Ziyâd’ın adını taşıyan Cebelitarık (Cebel-i Târık) üzerinden geçilerek Endülüs İslam medeniyeti kurulmuştur.',
  ),
  IlimSoruModel(
    id: 410,
    seviye: 4,
    konuTr: 'Hadis İlmi',
    soruTr: 'Anlamı Allah’a, lafzı ise Peygamber Efendimiz’e (s.a.v.) ait olan ve “Allah buyurdu ki...” şeklinde aktarılan hadis türü hangisidir?',
    seceneklerTr: ['Kudsî Hadis', 'Mütevâtir Hadis', 'Hasen Hadis', 'Maktû Hadis'],
    dogruIndex: 0,
    aciklamaTr: 'Kudsî (ilâhî) hadisler manası vahiy/ilham yoluyla Allah’tan gelip Peygamberimizin sözleriyle ifade edilen, ancak Kur’an olmayan rivayetlerdir.',
  ),
  IlimSoruModel(
    id: 411,
    seviye: 4,
    konuTr: 'Ayet Bilgisi',
    soruTr: 'Kur’an-ı Kerim’de “Tîk/Secde Ayeti” olarak bilinen tilavet secdesi gereken ayet sayısı kaçtır?',
    seceneklerTr: ['14', '10', '7', '18'],
    dogruIndex: 0,
    aciklamaTr: 'Hanefî mezhebine göre Kur’an-ı Kerim’de 14 yerde tilavet secdesi ayeti bulunmaktadır.',
  ),
  IlimSoruModel(
    id: 412,
    seviye: 4,
    konuTr: 'İslam Tarihi',
    soruTr: 'Bağdat’ta Abbâsî halifesi Me’mûn döneminde kurulan ünlü bilim ve tercüme merkezi hangisidir?',
    seceneklerTr: ['Beytülhikme', 'Nizâmiye Medresesi', 'Ezher', 'Karaviyyîn'],
    dogruIndex: 0,
    aciklamaTr: 'Beytülhikme, matematik, astronomi, tıp ve felsefe alanında İslam Altın Çağı’nın en büyük ilim merkezi olmuştur.',
  ),

  // ================= SEVİYE 5: ÂLİM (41–50. Gün — Detaylı Fıkıh, Siyer & Tefsir) =================
  IlimSoruModel(
    id: 501,
    seviye: 5,
    konuTr: 'Usûl-i Fıkıh',
    soruTr: 'Hanefî mezhebinin temel istinbat yöntemlerinden biri olan ve açık kıyastan daha güçlü bir delil/maslahat sebebiyle gizli kıyasa yönelmeyi ifade eden kavram hangisidir?',
    seceneklerTr: ['İstihsan', 'İstishab', 'Sedd-i Zerâî', 'Mesâlih-i Mürsele'],
    dogruIndex: 0,
    aciklamaTr: 'İstihsan, özellikle İmam Ebû Hanîfe ve talebelerinin fıkhî esneklik ve adalet için sıkça başvurduğu önemli bir usul delilidir.',
  ),
  IlimSoruModel(
    id: 502,
    seviye: 5,
    konuTr: 'Tefsir Usulü',
    soruTr: 'Bir ayetin veya surenin hangi olay veya soru üzerine indirildiğini inceleyen tefsir ilmi dalı hangisidir?',
    seceneklerTr: ['Esbâb-ı Nüzûl', 'Nâsih ve Mensûh', 'Garîbü’l-Kur’an', 'Müşkilü’l-Kur’an'],
    dogruIndex: 0,
    aciklamaTr: 'Esbâb-ı Nüzûl (iniş sebepleri), ayetlerin bağlamını ve murad-ı ilahiyi doğru anlamada temel bir tefsir disiplinidir.',
  ),
  IlimSoruModel(
    id: 503,
    seviye: 5,
    konuTr: 'Detaylı Fıkıh',
    soruTr: 'Hac ibadetinde ihrama girilmeden geçilmemesi gereken coğrafi sınırlara ne ad verilir?',
    seceneklerTr: ['Mîkât', 'Müzdelife', 'Mina', 'Hicr-i İsmâil'],
    dogruIndex: 0,
    aciklamaTr: 'Mîkât sınırları (Zülhuleyfe, Cuhfe, Karnülmenâzil, Yelemlem, Zâtüırk) dışarıdan gelen hacı ve umrecilerin ihrama girdiği noktalardır.',
  ),
  IlimSoruModel(
    id: 504,
    seviye: 5,
    konuTr: 'Siyer',
    soruTr: 'Peygamber Efendimiz’in (s.a.v.) katıldığı son gazve (sefer) hangisidir?',
    seceneklerTr: ['Tebük Gazvesi', 'Huneyn Gazvesi', 'Hayber Gazvesi', 'Mûte Seriyyesi'],
    dogruIndex: 0,
    aciklamaTr: 'Hicri 9. yılda Bizans tehlikesine karşı gerçekleştirilen Tebük Gazvesi (Gazvetü’l-Usre), Hz. Peygamber’in bizzat katıldığı son seferdir.',
  ),
  IlimSoruModel(
    id: 505,
    seviye: 5,
    konuTr: 'Tefsir İlmi',
    soruTr: 'Anlamı açık ve yoruma ihtiyaç bırakmayan ayetlere “muhkem”, birden fazla manaya ihtimali olan ayetlere ise ne ad verilir?',
    seceneklerTr: ['Müteşâbih', 'Mücmel', 'Mübeyyen', 'Mutlak'],
    dogruIndex: 0,
    aciklamaTr: 'Âl-i İmrân 7. ayette Kur’an ayetlerinin muhkem ve müteşâbih olarak iki kısma ayrıldığı bildirilir.',
  ),
  IlimSoruModel(
    id: 506,
    seviye: 5,
    konuTr: 'Detaylı Fıkıh',
    soruTr: 'Toprak ürünlerinden yağmur/nehir suyuyla sulanan arazilerde 1/10, emek ve masrafla sulanan arazilerde 1/20 oranında alınan zekâta ne denir?',
    seceneklerTr: ['Öşür', 'Haraç', 'Cizye', 'Rikâz'],
    dogruIndex: 0,
    aciklamaTr: 'Öşür (onda bir), tarım ürünlerinin hasat vaktinde verilen zekâtıdır (En’âm 6/141).',
  ),
  IlimSoruModel(
    id: 507,
    seviye: 5,
    konuTr: 'Siyer',
    soruTr: 'Peygamber Efendimiz’in (s.a.v.) risaletten önce Mekke’de mazlumların hakkını korumak için katıldığı erdemliler cemiyetinin adı nedir?',
    seceneklerTr: ['Hilfü’l-Fudûl', 'Dârünnedve', 'Ehl-i Suffe', 'Bîatü’r-Rıdvân'],
    dogruIndex: 0,
    aciklamaTr: 'Hz. Peygamber (s.a.v.) peygamberlikten sonra bile Hilfü’l-Fudûl anlaşmasını övmüş ve “Bugün çağrılsam yine katılırdım” buyurmuştur.',
  ),
  IlimSoruModel(
    id: 508,
    seviye: 5,
    konuTr: 'Tefsir İlmi',
    soruTr: '“Elif-Lâm-Mîm”, “Hâ-Mîm”, “Yâ-Sîn” gibi 29 surenin başında yer alan kesik harflere tefsir ilminde ne ad verilir?',
    seceneklerTr: ['Hurûf-ı Mukattaa', 'Fevâtih-i Siyâk', 'Aksâmü’l-Kur’an', 'Münâsebât'],
    dogruIndex: 0,
    aciklamaTr: 'Hurûf-ı Mukattaa, Kur’an’ın mucizevî belagatına işaret eden ve kesin ilmi Allah’a havale edilen müteşâbih harflerdir.',
  ),
  IlimSoruModel(
    id: 509,
    seviye: 5,
    konuTr: 'Detaylı Fıkıh',
    soruTr: 'Cemaatle namazda imama ilk rekâttan sonra yetişen kimseye fıkıhta ne ad verilir?',
    seceneklerTr: ['Mesbûk', 'Müdrik', 'Lâhik', 'Muktedî'],
    dogruIndex: 0,
    aciklamaTr: 'İmama başlangıçtan itibaren yetişene “müdrik”, bir veya daha fazla rekâtı kaçırıp yetişene “mesbûk”, başlayıp sonradan abdest vb. sebeple geri kalana “lâhik” denir.',
  ),
  IlimSoruModel(
    id: 510,
    seviye: 5,
    konuTr: 'Siyer',
    soruTr: 'Peygamber Efendimiz’in (s.a.v.) bizzat katılmayıp bir sahabinin komutasında gönderdiği askeri birliklere ne ad verilir?',
    seceneklerTr: ['Seriyye', 'Gazve', 'Fetih', 'Ribat'],
    dogruIndex: 0,
    aciklamaTr: 'Hz. Peygamber’in bizzat katıldığı seferlere “gazve”, komutan tayin ederek gönderdiği birliklere ise “seriyye” denir.',
  ),
  IlimSoruModel(
    id: 511,
    seviye: 5,
    konuTr: 'Detaylı Fıkıh',
    soruTr: 'Hac ibadetinde tek ihramla önce umre yapıp ihramdan çıktıktan sonra Zilhicce’nin 8. günü yeniden hac için ihrama girmeye ne ad verilir?',
    seceneklerTr: ['Temettu Haccı', 'İfrâd Haccı', 'Kırân Haccı', 'Bedel Haccı'],
    dogruIndex: 0,
    aciklamaTr: 'Temettu haccında umre ve hac ayrı ihramlarla yapılır ve şükür kurbanı (hedy) kesilir.',
  ),
  IlimSoruModel(
    id: 512,
    seviye: 5,
    konuTr: 'Tefsir İlmi',
    soruTr: '“Câmiu’l-Beyân” adlı rivayet tefsirinin müellifi olan büyük müfessir ve tarihçi kimdir?',
    seceneklerTr: ['İbn Cerîr et-Taberî', 'Fahreddin er-Râzî', 'Zemahşerî', 'Elmalılı Muhammed Hamdi Yazır'],
    dogruIndex: 0,
    aciklamaTr: 'Taberî (ö. 310/923), rivayet tefsiri geleneğinin zirvesi kabul edilen Câmiu’l-Beyân’ın yazarıdır.',
  ),

  // ================= SEVİYE 6: ALLÂME (51+ Gün — Uzman Seviyesi) =================
  IlimSoruModel(
    id: 601,
    seviye: 6,
    konuTr: 'Fıkıh Usulü • Uzman',
    soruTr: 'Fıkıh usulü ilmini sistematik olarak ilk kez “er-Risâle” adlı eseriyle tedvin eden imam kimdir?',
    seceneklerTr: ['İmam Şâfiî', 'İmam Ebû Hanîfe', 'İmam Mâlik', 'İmam Ahmed b. Hanbel'],
    dogruIndex: 0,
    aciklamaTr: 'İmam Muhammed b. İdrîs eş-Şâfiî’nin (ö. 204/820) “er-Risâle”si, fıkıh usulünde günümüze ulaşan ilk müstakil eserdir.',
  ),
  IlimSoruModel(
    id: 602,
    seviye: 6,
    konuTr: 'Kıraat İlmi • Uzman',
    soruTr: 'Bugün Türkiye’de ve İslam dünyasının büyük çoğunluğunda yaygın olarak okunan kıraat rivayeti hangisidir?',
    seceneklerTr: ['Âsım kıraatinin Hafs rivayeti', 'Nâfi kıraatinin Verş rivayeti', 'Ebû Amr kıraatinin Dûrî rivayeti', 'İbn Kesîr kıraatinin Bezzî rivayeti'],
    dogruIndex: 0,
    aciklamaTr: 'İmam Âsım’ın Hafs rivayeti İslam dünyasının çoğunluğunda, Nâfi’nin Verş rivayeti ise özellikle Kuzey ve Batı Afrika’da okunmaktadır.',
  ),
  IlimSoruModel(
    id: 603,
    seviye: 6,
    konuTr: 'Kelâm • Uzman',
    soruTr: '“Kitâbü’t-Tevhîd” ve “Te’vîlâtü’l-Kur’an” eserleriyle Sünnî kelâm ekollerinden birini kuran Semerkantlı büyük âlim kimdir?',
    seceneklerTr: ['İmam Ebû Mansûr el-Mâtürîdî', 'İmam Ebü’l-Hasan el-Eş’arî', 'İmam Gazzâlî', 'İmam Tahâvî'],
    dogruIndex: 0,
    aciklamaTr: 'İmam Mâtürîdî (ö. 333/944), akıl ve nakil dengesini esas alan Mâtürîdîlik itikat ekolünün kurucusudur.',
  ),
  IlimSoruModel(
    id: 604,
    seviye: 6,
    konuTr: 'Hadis Usulü • Uzman',
    soruTr: 'Senedinde sahabi râvisi atlanarak doğrudan tâbiînin “Resûlullah buyurdu ki” şeklinde rivayet ettiği hadise ne ad verilir?',
    seceneklerTr: ['Mürsel Hadis', 'Muallak Hadis', 'Müdelles Hadis', 'Şâz Hadis'],
    dogruIndex: 0,
    aciklamaTr: 'Mürsel hadis, tâbiînin arada sahabiyi zikretmeden doğrudan Peygamberimiz’e (s.a.v.) isnat ettiği rivayettir.',
  ),
  IlimSoruModel(
    id: 605,
    seviye: 6,
    konuTr: 'İslam Hukuku • Uzman',
    soruTr: 'İslam hukukunda “Makâsıdü’ş-Şerîa” (Zarûrât-ı Hamse) olarak koruma altına alınan beş temel değerden biri olmayan hangisidir?',
    seceneklerTr: ['Şöhretin korunması', 'Dinin korunması', 'Aklın korunması', 'Neslin korunması'],
    dogruIndex: 0,
    aciklamaTr: 'Zarûrât-ı Hamse: Dinin, canın, aklın, neslin ve malın korunmasıdır (İmam Gazzâlî ve Şâtıbî tarafından sistemleştirilmiştir).',
  ),
  IlimSoruModel(
    id: 606,
    seviye: 6,
    konuTr: 'Tefsir Tarihi • Uzman',
    soruTr: '“Mefâtîhu’l-Gayb” (Tefsîr-i Kebîr) adlı kapsamlı dirayet tefsirinin müellifi kimdir?',
    seceneklerTr: ['Fahreddin er-Râzî', 'İbn Kesîr', 'Kurtubî', 'Beyzâvî'],
    dogruIndex: 0,
    aciklamaTr: 'Fahreddin er-Râzî (ö. 606/1210), kelâmî ve felsefî tahlilleriyle tanınan Mefâtîhu’l-Gayb’ı kaleme almıştır.',
  ),
  IlimSoruModel(
    id: 607,
    seviye: 6,
    konuTr: 'Fıkıh • Uzman',
    soruTr: 'Mecelle-i Ahkâm-ı Adliyye’nin 99 küllî kaidesinden biri olan “Meşakkat teysîri celbeder” ilkesi ne anlama gelir?',
    seceneklerTr: ['Zorluk kolaylığı getirir', 'Şüphe ile yakin zâil olmaz', 'Âdet muhakkemdir', 'Zarar izâle olunur'],
    dogruIndex: 0,
    aciklamaTr: '“Meşakkat teysîri celbeder” (Zorluk kolaylığı doğurur), seferde namazı kısaltma ve hastalıkta teyemmüm gibi ruhsatların temel ilkesidir.',
  ),
  IlimSoruModel(
    id: 608,
    seviye: 6,
    konuTr: 'İslam Tarihi • Uzman',
    soruTr: 'İslam dünyasında sosyoloji ve tarih felsefesinin öncüsü sayılan “Mukaddime” adlı eserin yazarı kimdir?',
    seceneklerTr: ['İbn Haldûn', 'İbn Sînâ', 'Fârâbî', 'Bîrûnî'],
    dogruIndex: 0,
    aciklamaTr: 'İbn Haldûn (ö. 808/1406), asabiyet ve umran teorileriyle dünya tarih felsefesine yön veren Mukaddime’yi yazmıştır.',
  ),
  IlimSoruModel(
    id: 609,
    seviye: 6,
    konuTr: 'Hadis Usulü • Uzman',
    soruTr: 'Hadis râvilerinin güvenilirlik (adalet) ve hafıza (zabt) durumlarını inceleyen ilim dalına ne ad verilir?',
    seceneklerTr: ['Cerh ve Ta’dîl', 'Muhtelifü’l-Hadîs', 'İlelü’l-Hadîs', 'Esbâb-ı Vürûd'],
    dogruIndex: 0,
    aciklamaTr: 'Cerh ve Ta’dîl ilmi, hadis senedindeki râvilerin doğruluk ve zabt yönünden değerlendirilmesini sağlar.',
  ),
  IlimSoruModel(
    id: 610,
    seviye: 6,
    konuTr: 'Kur’an İlimleri • Uzman',
    soruTr: 'İki farklı ayet arasında ilk bakışta çelişki varmış gibi görünen ifadelerin uzlaştırılmasını inceleyen Kur’an ilmi hangisidir?',
    seceneklerTr: ['Müşkilü’l-Kur’an', 'İ’câzü’l-Kur’an', 'Aksâmü’l-Kur’an', 'Emsâlü’l-Kur’an'],
    dogruIndex: 0,
    aciklamaTr: 'Müşkilü’l-Kur’an, ayetler arasındaki zahiri ihtilaf izlenimini bağlam ve dil kurallarıyla izah eden ilim dalıdır.',
  ),
  IlimSoruModel(
    id: 611,
    seviye: 6,
    konuTr: 'Hanefî Fıkhı • Uzman',
    soruTr: 'İmam Ebû Hanîfe’nin fıkhını tedvin edip “Zâhirü’r-Rivâye” kitaplarını kaleme alan büyük talebesi kimdir?',
    seceneklerTr: ['İmam Muhammed eş-Şeybânî', 'İmam Ebû Yûsuf', 'İmam Züfer', 'Hasan b. Ziyâd'],
    dogruIndex: 0,
    aciklamaTr: 'İmam Muhammed b. Hasan eş-Şeybânî (el-Asl, el-Câmiu’s-Sagîr, el-Câmiu’l-Kebîr vb.) Hanefî mezhebinin temel metinlerini yazmıştır.',
  ),
  IlimSoruModel(
    id: 612,
    seviye: 6,
    konuTr: 'Tefsir & Tasavvuf • Uzman',
    soruTr: 'Osmanlı’nın son dönemi ve Cumhuriyet başında TBMM kararıyla kaleme alınan “Hak Dini Kur’an Dili” tefsirinin müellifi kimdir?',
    seceneklerTr: ['Elmalılı Muhammed Hamdi Yazır', 'Ömer Nasuhi Bilmen', 'Babanzâde Ahmed Naîm', 'Hasan Basri Çantay'],
    dogruIndex: 0,
    aciklamaTr: 'Elmalılı Muhammed Hamdi Yazır’ın 9 ciltlik “Hak Dini Kur’an Dili” eseri Türkçe yazılmış en kapsamlı tefsirlerden biridir.',
  ),
];

// ============================================================================
// DURUM MODELİ VE YEREL KALICI SERVİS (TARİH BAZLI GÜNLÜK SERİ & RÜTBE)
// ============================================================================

class IlimYolculuguDurum {
  final int mevcutSeri;
  final int enYuksekSeri;
  final int toplamCozulenGun;
  final String? sonTamamlananTarih;
  final bool bugunTamamlandi;
  final int bugunSkor;
  final List<int> cozulenSoruIdleri;

  const IlimYolculuguDurum({
    this.mevcutSeri = 0,
    this.enYuksekSeri = 0,
    this.toplamCozulenGun = 0,
    this.sonTamamlananTarih,
    this.bugunTamamlandi = false,
    this.bugunSkor = 0,
    this.cozulenSoruIdleri = const [],
  });

  /// Mevcut aktif gün numarası (1'den başlar: henüz 0 gün çözüldüyse 1. gün)
  int get aktifGunNo => bugunTamamlandi ? toplamCozulenGun : toplamCozulenGun + 1;

  /// 6 kademeli rütbe hesabı (1–10 Talebe, 11–20 Müdavim, 21–30 Kâşif, 31–40 Müderris, 41–50 Âlim, 51+ Allâme)
  IlimRutbeModel get rutbe {
    final g = toplamCozulenGun == 0 ? 1 : toplamCozulenGun;
    if (g <= 10) return kIlimRutbeleri[0];
    if (g <= 20) return kIlimRutbeleri[1];
    if (g <= 30) return kIlimRutbeleri[2];
    if (g <= 40) return kIlimRutbeleri[3];
    if (g <= 50) return kIlimRutbeleri[4];
    return kIlimRutbeleri[5];
  }

  /// Bugünün 3 sorusunun zorluk seviyesi (aktif gün numarasına göre)
  IlimRutbeModel get bugununZorlukRutbesi {
    final g = aktifGunNo;
    if (g <= 10) return kIlimRutbeleri[0];
    if (g <= 20) return kIlimRutbeleri[1];
    if (g <= 30) return kIlimRutbeleri[2];
    if (g <= 40) return kIlimRutbeleri[3];
    if (g <= 50) return kIlimRutbeleri[4];
    return kIlimRutbeleri[5];
  }

  IlimRutbeModel? get sonrakiRutbe {
    final idx = rutbe.seviye; // 1..6 -> sonraki index
    if (idx >= kIlimRutbeleri.length) return null;
    return kIlimRutbeleri[idx];
  }

  /// Mevcut rütbe içindeki ilerleme oranı (0.0 .. 1.0)
  double get rutbeIlerlemeOrani {
    final r = rutbe;
    if (r.bitisGun == null) {
      // Allâme (51..60 ve sonrası sonsuz)
      final allameGun = (toplamCozulenGun - 50).clamp(0, 10);
      return (allameGun / 10.0).clamp(0.0, 1.0);
    }
    final aralik = (r.bitisGun! - r.baslangicGun + 1);
    final tamamlananBuRutbede = (toplamCozulenGun - (r.baslangicGun - 1)).clamp(0, aralik);
    return (tamamlananBuRutbede / aralik).clamp(0.0, 1.0);
  }

  /// 60 günlük yolculuk genel ilerleme oranı
  double get altmisGunIlerlemeOrani => (toplamCozulenGun / 60.0).clamp(0.0, 1.0);

  int get sonrakiRutbeyeKalanGun {
    final r = rutbe;
    if (r.bitisGun == null) return 0;
    return (r.bitisGun! - toplamCozulenGun).clamp(0, 10);
  }
}

class IlimYolculuguServisi {
  static const String _stateKey = 'vakti_beraat_ilim_yolculugu_v1';
  static SharedPreferences? _prefs;

  static Future<void> baslat() async {
    try {
      _prefs ??= await SharedPreferences.getInstance();
      await MiniOyunRekorServisi.baslat();
    } catch (_) {}
  }

  static String bugunKodu([DateTime? ref]) {
    final d = ref ?? DateTime.now();
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  static String dunKodu([DateTime? ref]) {
    final d = (ref ?? DateTime.now()).subtract(const Duration(days: 1));
    return bugunKodu(d);
  }

  static Map<String, dynamic> _hamOku() {
    try {
      final raw = _prefs?.getString(_stateKey) ?? web.window.localStorage.getItem(_stateKey);
      if (raw != null && raw.isNotEmpty) {
        return Map<String, dynamic>.from(jsonDecode(raw) as Map);
      }
    } catch (_) {}
    return {};
  }

  static void _hamKaydet(Map<String, dynamic> veri) {
    try {
      final encoded = jsonEncode(veri);
      _prefs?.setString(_stateKey, encoded);
      web.window.localStorage.setItem(_stateKey, encoded);
    } catch (_) {}
  }

  /// Güncel durumu yükler; kullanıcı bir gün kaçırdıysa günlük seriyi (streak) sıfırlar.
  static IlimYolculuguDurum durumuYukle() {
    final veri = _hamOku();
    final bugun = bugunKodu();
    final dun = dunKodu();

    int seri = (veri['mevcutSeri'] as num?)?.toInt() ?? 0;
    final enYuksek = (veri['enYuksekSeri'] as num?)?.toInt() ?? 0;
    final toplamGun = (veri['toplamCozulenGun'] as num?)?.toInt() ?? 0;
    final sonTarih = veri['sonTamamlananTarih'] as String?;
    final cozulenIds = (veri['cozulenSoruIdleri'] as List<dynamic>?)
            ?.map((e) => (e as num).toInt())
            .toList() ??
        [];

    final bugunTamamlandi = sonTarih == bugun;
    final bugunSkor = bugunTamamlandi ? ((veri['bugunSkor'] as num?)?.toInt() ?? 0) : 0;

    // Bir gün bile kaçırıldıysa (son tamamlanan ne bugün ne de dünse) seri sıfırlanır!
    if (sonTarih != null && sonTarih != bugun && sonTarih != dun && seri > 0) {
      seri = 0;
      veri['mevcutSeri'] = 0;
      _hamKaydet(veri);
    }

    return IlimYolculuguDurum(
      mevcutSeri: seri,
      enYuksekSeri: enYuksek,
      toplamCozulenGun: toplamGun,
      sonTamamlananTarih: sonTarih,
      bugunTamamlandi: bugunTamamlandi,
      bugunSkor: bugunSkor,
      cozulenSoruIdleri: cozulenIds,
    );
  }

  /// Aktif rütbe seviyesine uygun günlük 3 soruyu tarih bazlı deterministik + tekrarsız seçer.
  static List<IlimSoruModel> gununUcSorusunuGetir({
    required IlimYolculuguDurum durum,
    bool pratikModu = false,
  }) {
    final seviye = durum.bugununZorlukRutbesi.seviye;
    final bugun = bugunKodu();
    final veri = _hamOku();

    // Gün içi tekrar açılışta aynı 3 soruyu (şıkları taze karıştırarak) döndür
    if (!pratikModu && veri['bugunSoruTarihi'] == bugun && veri['bugunSoruIdleri'] is List) {
      final cachedIds = (veri['bugunSoruIdleri'] as List).map((e) => (e as num).toInt()).toList();
      final bulunanlar = cachedIds
          .map((id) => kIlimYolculuguSorulari.where((s) => s.id == id).firstOrNull)
          .whereType<IlimSoruModel>()
          .toList();
      if (bulunanlar.length == 3) {
        return bulunanlar.map((s) => s.karistir()).toList();
      }
    }

    // Seviye 6 (Allâme): Uzman (6) + İleri/Zor (4, 5) karışık zor havuz
    List<IlimSoruModel> havuz = seviye == 6
        ? kIlimYolculuguSorulari.where((s) => s.seviye >= 4).toList()
        : kIlimYolculuguSorulari.where((s) => s.seviye == seviye).toList();

    final cozulenSet = durum.cozulenSoruIdleri.toSet();
    List<IlimSoruModel> adaylar = havuz.where((s) => !cozulenSet.contains(s.id)).toList();

    // Bu seviyedeki tüm sorular bittiyse havuzu tazele
    if (adaylar.length < 3) {
      adaylar = List<IlimSoruModel>.from(havuz);
    }

    adaylar.shuffle(math.Random());
    final secilenler = adaylar.take(3).map((s) => s.karistir()).toList();

    if (!pratikModu) {
      veri['bugunSoruTarihi'] = bugun;
      veri['bugunSoruIdleri'] = secilenler.map((s) => s.id).toList();
      _hamKaydet(veri);
    }

    return secilenler;
  }

  /// Bugünün 3 soruluk İlim Yolculuğu testini tamamlayıp seriyi ve rütbeyi günceller.
  static IlimYolculuguDurum bugunuTamamla({
    required int dogruSayisi,
    required List<int> soruIdleri,
  }) {
    final onceki = durumuYukle();
    final bugun = bugunKodu();
    final dun = dunKodu();

    // Zaten bugün tamamlandıysa (ör. pratik modunda) seriyi mükerrer artırma
    if (onceki.bugunTamamlandi) {
      return onceki;
    }

    final yeniSeri = onceki.sonTamamlananTarih == dun ? onceki.mevcutSeri + 1 : 1;
    final yeniEnYuksek = math.max(onceki.enYuksekSeri, yeniSeri);
    final yeniToplamGun = onceki.toplamCozulenGun + 1;
    final yeniCozulenIds = {...onceki.cozulenSoruIdleri, ...soruIdleri}.toList();

    final veri = _hamOku();
    veri['mevcutSeri'] = yeniSeri;
    veri['enYuksekSeri'] = yeniEnYuksek;
    veri['toplamCozulenGun'] = yeniToplamGun;
    veri['sonTamamlananTarih'] = bugun;
    veri['bugunSkor'] = dogruSayisi;
    veri['cozulenSoruIdleri'] = yeniCozulenIds;
    _hamKaydet(veri);

    return IlimYolculuguDurum(
      mevcutSeri: yeniSeri,
      enYuksekSeri: yeniEnYuksek,
      toplamCozulenGun: yeniToplamGun,
      sonTamamlananTarih: bugun,
      bugunTamamlandi: true,
      bugunSkor: dogruSayisi,
      cozulenSoruIdleri: yeniCozulenIds,
    );
  }
}

// ============================================================================
// MODÜLER "OYUN" ALANI SEKMESİ (İLİM YOLCULUĞU + AŞAMA 4 MİNİ OYUN SLOTLARI)
// ============================================================================

class OyunAlaniSekmesi extends StatefulWidget {
  final ModernTema tema;
  final String dil;

  const OyunAlaniSekmesi({
    super.key,
    required this.tema,
    required this.dil,
  });

  @override
  State<OyunAlaniSekmesi> createState() => _OyunAlaniSekmesiState();
}

class _OyunAlaniSekmesiState extends State<OyunAlaniSekmesi> {
  late IlimYolculuguDurum _durum;
  Timer? _sayacTimer;
  Duration _geceyeKalan = Duration.zero;

  @override
  void initState() {
    super.initState();
    _durum = IlimYolculuguServisi.durumuYukle();
    _geceyeKalaniHesapla();
    _sayacTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) _geceyeKalaniHesapla();
    });
  }

  @override
  void dispose() {
    _sayacTimer?.cancel();
    super.dispose();
  }

  void _geceyeKalaniHesapla() {
    final simdi = DateTime.now();
    final yarin = DateTime(simdi.year, simdi.month, simdi.day + 1);
    setState(() => _geceyeKalan = yarin.difference(simdi));
  }

  String _sureFormatla(Duration d) {
    final s = d.inHours.toString().padLeft(2, '0');
    final dk = (d.inMinutes % 60).toString().padLeft(2, '0');
    final sn = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$s:$dk:$sn';
  }

  Future<void> _ilimYolculuguTestiniAc() async {
    // Günlük kilit: Bugünün 3 sorusu tamamlandıysa ertesi güne kadar tekrar çözülemez
    if (_durum.bugunTamamlandi) return;
    final guncelDurum = await Navigator.push<IlimYolculuguDurum>(
      context,
      MaterialPageRoute(
        builder: (_) => IlimYolculuguTestEkrani(
          tema: widget.tema,
          dil: widget.dil,
          durum: _durum,
          pratikModu: false,
        ),
      ),
    );
    if (mounted) {
      setState(() {
        _durum = guncelDurum ?? IlimYolculuguServisi.durumuYukle();
      });
    }
  }

  Future<void> _gununSonucunuPaylas() async {
    final dil = widget.dil;
    final rutbe = _durum.rutbe.ad(dil);
    final metin =
        '🌙 Vakt-i Beraat • İlim Yolculuğu\n'
        '🔥 Günlük Seri: ${_durum.mevcutSeri}. Gün\n'
        '🏅 Rütbem: $rutbe (${_durum.toplamCozulenGun}. Gün)\n'
        '✅ Bugünün Skoru: ${_durum.bugunSkor} / 3\n'
        'Sen de her gün 3 soruyla İlim Yolculuğu’na katıl!';
    await Clipboard.setData(ClipboardData(text: metin));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 2),
          backgroundColor: widget.tema.kartRengi,
          behavior: SnackBarBehavior.floating,
          content: Text(
            Ceviri.sec(
              dil,
              tr: 'Skorun paylaşıma hazır! Panoya kopyalandı.',
              en: 'Your score has been copied to clipboard!',
            ),
            style: TextStyle(color: widget.tema.yaziRengi, fontSize: 12.5),
          ),
        ),
      );
  }

  Future<void> _miniOyunAc(Widget ekran) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => ekran));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final tema = widget.tema;
    final dil = widget.dil;
    final rutbe = _durum.rutbe;
    final sonraki = _durum.sonrakiRutbe;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      children: [
        // 1. İLİM YOLCULUĞU ANA KAHRAMAN KARTI
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                tema.kartRengi,
                rutbe.renk.withValues(alpha: 0.14),
              ],
            ),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: tema.vurguAltin.withValues(alpha: 0.55),
              width: 1.3,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.16),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Üst Başlık + Rütbe Rozeti
              Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: rutbe.renk.withValues(alpha: 0.18),
                      border: Border.all(color: rutbe.renk, width: 2),
                    ),
                    child: Icon(rutbe.ikon, color: rutbe.renk, size: 28),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              Ceviri.sec(
                                dil,
                                tr: 'İLİM YOLCULUĞU',
                                en: 'JOURNEY OF KNOWLEDGE',
                                de: 'WISSENSREISE',
                                fr: 'VOYAGE DU SAVOIR',
                              ),
                              style: TextStyle(
                                color: tema.vurguAltin,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.0,
                              ),
                            ),
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFF6D00).withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: const Color(0xFFFF9100).withValues(alpha: 0.7),
                                ),
                              ),
                              child: Text(
                                _durum.mevcutSeri > 0
                                    ? '🔥 ${_durum.mevcutSeri}. Gün'
                                    : Ceviri.sec(dil, tr: '🔥 Seri Başlat', en: '🔥 Start Streak'),
                                style: const TextStyle(
                                  color: Color(0xFFFF9100),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 11.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${rutbe.seviye}. Kademe • ${rutbe.ad(dil)}',
                          style: TextStyle(
                            fontFamily: 'Lora',
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                            color: tema.yaziRengi,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          rutbe.konuOzeti(dil),
                          style: TextStyle(
                            fontSize: 11.5,
                            color: tema.ikincilYazi,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // 3'lü İstatistik Şeridi (Günlük Seri | Toplam Çözülen Gün | En Uzun Seri)
              Row(
                children: [
                  Expanded(
                    child: _istatistikKutusu(
                      tema: tema,
                      etiket: Ceviri.sec(dil, tr: 'Günlük Seri', en: 'Daily Streak'),
                      deger: '🔥 ${_durum.mevcutSeri}',
                      alt: Ceviri.sec(dil, tr: 'Üst üste gün', en: 'Days in a row'),
                      vurgu: const Color(0xFFFF9100),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _istatistikKutusu(
                      tema: tema,
                      etiket: Ceviri.sec(dil, tr: 'Toplam Gün', en: 'Total Days'),
                      deger: '${_durum.toplamCozulenGun}',
                      alt: Ceviri.sec(dil, tr: '60+ yolculuk', en: '60+ journey'),
                      vurgu: tema.vurguAltin,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _istatistikKutusu(
                      tema: tema,
                      etiket: Ceviri.sec(dil, tr: 'En Uzun Seri', en: 'Best Streak'),
                      deger: '🏆 ${_durum.enYuksekSeri}',
                      alt: rutbe.zorlukEtiketi(dil),
                      vurgu: rutbe.renk,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Görsel Rütbe İlerleme Çubuğu
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: tema.arkaPlan.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: tema.vurguAltin.withValues(alpha: 0.25)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          sonraki != null
                              ? '${rutbe.ad(dil)} → ${sonraki.ad(dil)}'
                              : Ceviri.sec(
                                  dil,
                                  tr: 'Allâme • Zirve Rütbesi (Sonsuz)',
                                  en: 'Allâme • Master Rank (Endless)',
                                ),
                          style: TextStyle(
                            color: tema.yaziRengi,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                        Text(
                          sonraki != null
                              ? Ceviri.sec(
                                  dil,
                                  tr: '${_durum.sonrakiRutbeyeKalanGun} gün kaldı',
                                  en: '${_durum.sonrakiRutbeyeKalanGun}d left',
                                )
                              : '${_durum.toplamCozulenGun}. Gün',
                          style: TextStyle(
                            color: tema.vurguAltin,
                            fontWeight: FontWeight.w700,
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: _durum.rutbeIlerlemeOrani,
                        minHeight: 9,
                        backgroundColor: tema.kartRengi,
                        valueColor: AlwaysStoppedAnimation<Color>(rutbe.renk),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          Ceviri.sec(
                            dil,
                            tr: '60 Günlük İlim Yolculuğu: ${_durum.toplamCozulenGun} / 60 Gün',
                            en: '60-Day Journey: ${_durum.toplamCozulenGun} / 60 Days',
                          ),
                          style: TextStyle(color: tema.ikincilYazi, fontSize: 11),
                        ),
                        Text(
                          '%${(_durum.altmisGunIlerlemeOrani * 100).round()}',
                          style: TextStyle(
                            color: tema.vurguAltin,
                            fontWeight: FontWeight.bold,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Günün 3 Soruluk Mini Test Aksiyon Alanı (Tamamlandığında Ertesi Güne Kadar Kilitli)
              if (!_durum.bugunTamamlandi) ...[
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: tema.vurguAltin,
                    foregroundColor: tema.arkaPlan,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: _ilimYolculuguTestiniAc,
                  icon: const Icon(Icons.play_arrow_rounded, size: 22),
                  label: Text(
                    Ceviri.sec(
                      dil,
                      tr: '${_durum.aktifGunNo}. Gün Testini Başlat (3 Soru)',
                      en: 'Start Day ${_durum.aktifGunNo} Quest (3 Questions)',
                    ),
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5),
                  ),
                ),
              ] else ...[
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF2ECC71).withValues(alpha: 0.13),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: const Color(0xFF2ECC71).withValues(alpha: 0.62),
                      width: 1.2,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: const Color(0xFF2ECC71).withValues(alpha: 0.18),
                            ),
                            child: const Icon(
                              Icons.lock_clock_rounded,
                              color: Color(0xFF2ECC71),
                              size: 21,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  Ceviri.sec(
                                    dil,
                                    tr: 'Bugünün yolculuğu tamamlandı',
                                    en: 'Today’s journey is completed',
                                  ),
                                  style: const TextStyle(
                                    color: Color(0xFF2ECC71),
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13.5,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  Ceviri.sec(
                                    dil,
                                    tr: 'Yarın yeni sorularla devam et • Kalan: ${_sureFormatla(_geceyeKalan)}',
                                    en: 'Continue tomorrow with new questions • ${_sureFormatla(_geceyeKalan)}',
                                  ),
                                  style: TextStyle(color: tema.ikincilYazi, fontSize: 11.5),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: tema.vurguAltin.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: tema.vurguAltin.withValues(alpha: 0.55),
                              ),
                            ),
                            child: Text(
                              '${_durum.bugunSkor} / 3',
                              style: TextStyle(
                                color: tema.vurguAltin,
                                fontWeight: FontWeight.w900,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 11),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: tema.vurguAltin.withValues(alpha: 0.65)),
                          foregroundColor: tema.vurguAltin,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: _gununSonucunuPaylas,
                        icon: const Icon(Icons.share_rounded, size: 17),
                        label: Text(
                          Ceviri.sec(
                            dil,
                            tr: 'Bugünün Skorunu ve Serini Paylaş',
                            en: 'Share Today’s Score & Streak',
                          ),
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 18),

        // 2. 6 KADEMELİ RÜTBE YOL HARİTASI
        Text(
          Ceviri.sec(
            dil,
            tr: '6 Kademeli Rütbe ve Zorluk Basamakları',
            en: '6-Tier Rank & Difficulty Roadmap',
          ),
          style: TextStyle(
            fontFamily: 'Lora',
            color: tema.vurguAltin,
            fontWeight: FontWeight.bold,
            fontSize: 14.5,
          ),
        ),
        const SizedBox(height: 10),
        ...kIlimRutbeleri.map((r) {
          final acik = _durum.toplamCozulenGun >= r.baslangicGun || r.seviye == 1;
          final mevcut = r.seviye == rutbe.seviye;
          final tamamlandi = r.bitisGun != null && _durum.toplamCozulenGun >= r.bitisGun!;
          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(
              color: mevcut ? r.renk.withValues(alpha: 0.14) : tema.kartRengi,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(
                color: mevcut
                    ? r.renk
                    : tema.vurguAltin.withValues(alpha: acik ? 0.35 : 0.16),
                width: mevcut ? 1.6 : 1.0,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: acik
                        ? r.renk.withValues(alpha: 0.2)
                        : tema.arkaPlan.withValues(alpha: 0.5),
                    border: Border.all(
                      color: acik ? r.renk : tema.ikincilYazi.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Icon(
                    tamamlandi ? Icons.check_rounded : (acik ? r.ikon : Icons.lock_outline_rounded),
                    color: acik ? r.renk : tema.ikincilYazi,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            '${r.seviye}. ${r.ad(dil)}',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13.5,
                              color: acik ? tema.yaziRengi : tema.ikincilYazi,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: (mevcut ? r.renk : tema.vurguAltin).withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              r.gunAraligi(dil),
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: mevcut ? r.renk : tema.vurguAltin,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        r.konuOzeti(dil),
                        style: TextStyle(
                          fontSize: 11.5,
                          color: tema.ikincilYazi,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
                if (mevcut)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: r.renk,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      Ceviri.sec(dil, tr: 'Aktif', en: 'Active'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
          );
        }),

        const SizedBox(height: 16),

        // 3. MODÜLER MİNİ OYUNLAR ALANI (ESMAÜL HÜSNA EŞLEŞTİRME + AYET / SURE TAHMİNİ)
        Row(
          children: [
            Icon(Icons.extension_rounded, color: tema.vurguAltin, size: 19),
            const SizedBox(width: 8),
            Text(
              Ceviri.sec(
                dil,
                tr: 'İslami Mini Oyunlar',
                en: 'Islamic Mini Games',
              ),
              style: TextStyle(
                fontFamily: 'Lora',
                color: tema.vurguAltin,
                fontWeight: FontWeight.bold,
                fontSize: 14.5,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _miniOyunKarti(
                tema: tema,
                ikon: Icons.timer_rounded,
                vurguRengi: const Color(0xFF26A69A),
                baslik: Ceviri.sec(dil, tr: 'Esmaül Hüsna\nEşleştirme', en: 'Asma-ul Husna\nMatch'),
                altMetin: Ceviri.sec(dil, tr: '30 sn • 99 İsim', en: '30s • 99 Names'),
                rekorMetni: '🏆 Rekor: ${MiniOyunRekorServisi.esmaRekorGetir()}',
                onTap: () => _miniOyunAc(
                  EsmaulHusnaEslestirmeEkrani(tema: tema, dil: dil),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _miniOyunKarti(
                tema: tema,
                ikon: Icons.menu_book_rounded,
                vurguRengi: const Color(0xFF42A5F5),
                baslik: Ceviri.sec(dil, tr: 'Ayet / Sure\nTahmini', en: 'Verse / Surah\nGuess'),
                altMetin: Ceviri.sec(dil, tr: '36 Seçkin Ayet', en: '36 Selected Verses'),
                rekorMetni: '🏆 Rekor: ${MiniOyunRekorServisi.ayetSureRekorGetir()}/10',
                onTap: () => _miniOyunAc(
                  AyetSureTahminiEkrani(tema: tema, dil: dil),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _istatistikKutusu({
    required ModernTema tema,
    required String etiket,
    required String deger,
    required String alt,
    required Color vurgu,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: tema.arkaPlan.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: vurgu.withValues(alpha: 0.35)),
      ),
      child: Column(
        children: [
          Text(
            etiket,
            style: TextStyle(color: tema.ikincilYazi, fontSize: 10.5, fontWeight: FontWeight.w600),
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Text(
            deger,
            style: TextStyle(
              color: vurgu,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            alt,
            style: TextStyle(color: tema.ikincilYazi, fontSize: 10),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _miniOyunKarti({
    required ModernTema tema,
    required IconData ikon,
    required Color vurguRengi,
    required String baslik,
    required String altMetin,
    required String rekorMetni,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                tema.kartRengi,
                vurguRengi.withValues(alpha: 0.14),
              ],
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: tema.vurguAltin.withValues(alpha: 0.45),
              width: 1.1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: vurguRengi.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(ikon, color: vurguRengi, size: 21),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: tema.vurguAltin,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      'Oyna',
                      style: TextStyle(
                        color: tema.arkaPlan,
                        fontWeight: FontWeight.bold,
                        fontSize: 10.5,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 11),
              Text(
                baslik,
                style: TextStyle(
                  fontFamily: 'Lora',
                  color: tema.yaziRengi,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                altMetin,
                style: TextStyle(
                  color: tema.ikincilYazi,
                  fontSize: 11,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: tema.arkaPlan.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: tema.vurguAltin.withValues(alpha: 0.3)),
                ),
                child: Text(
                  rekorMetni,
                  style: TextStyle(
                    color: tema.vurguAltin,
                    fontWeight: FontWeight.bold,
                    fontSize: 10.5,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// İLİM YOLCULUĞU — GÜNLÜK 3 SORULUK MİNİ TEST EKRANI
// ============================================================================

class IlimYolculuguTestEkrani extends StatefulWidget {
  final ModernTema tema;
  final String dil;
  final IlimYolculuguDurum durum;
  final bool pratikModu;

  const IlimYolculuguTestEkrani({
    super.key,
    required this.tema,
    required this.dil,
    required this.durum,
    this.pratikModu = false,
  });

  @override
  State<IlimYolculuguTestEkrani> createState() => _IlimYolculuguTestEkraniState();
}

class _IlimYolculuguTestEkraniState extends State<IlimYolculuguTestEkrani> {
  late List<IlimSoruModel> _sorular;
  int _aktifIdx = 0;
  int? _secilenIdx;
  bool _cevapVerildi = false;
  int _dogruSayisi = 0;
  bool _tamamlandi = false;
  late IlimYolculuguDurum _guncelDurum;
  bool _rutbeAtlandi = false;

  @override
  void initState() {
    super.initState();
    _guncelDurum = widget.durum;
    _sorular = IlimYolculuguServisi.gununUcSorusunuGetir(
      durum: widget.durum,
      pratikModu: widget.pratikModu,
    );
  }

  void _secenekSec(int idx) {
    if (_cevapVerildi) return;
    HapticFeedback.mediumImpact();
    setState(() {
      _secilenIdx = idx;
      _cevapVerildi = true;
      if (idx == _sorular[_aktifIdx].dogruIndex) {
        _dogruSayisi++;
      }
    });
  }

  void _sonraki() {
    HapticFeedback.selectionClick();
    if (_aktifIdx + 1 < _sorular.length) {
      setState(() {
        _aktifIdx++;
        _secilenIdx = null;
        _cevapVerildi = false;
      });
    } else {
      HapticFeedback.heavyImpact();
      final oncekiRutbe = _guncelDurum.rutbe.seviye;
      if (!widget.pratikModu) {
        _guncelDurum = IlimYolculuguServisi.bugunuTamamla(
          dogruSayisi: _dogruSayisi,
          soruIdleri: _sorular.map((s) => s.id).toList(),
        );
      }
      setState(() {
        _rutbeAtlandi = _guncelDurum.rutbe.seviye > oncekiRutbe;
        _tamamlandi = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = widget.tema;
    final dil = widget.dil;
    final rutbe = _guncelDurum.bugununZorlukRutbesi;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.pop(context, _guncelDurum);
      },
      child: Scaffold(
        backgroundColor: tema.arkaPlan,
        appBar: AppBar(
          backgroundColor: tema.karanlikMi ? tema.arkaPlan : const Color(0xFF0F3D2E),
          elevation: 0,
          leading: IconButton(
            icon: Icon(Icons.arrow_back_ios_new_rounded, color: tema.vurguAltin),
            onPressed: () => Navigator.pop(context, _guncelDurum),
          ),
          title: Text(
            widget.pratikModu
                ? '${rutbe.ad(dil)} • Pratik'
                : 'İlim Yolculuğu • ${widget.durum.aktifGunNo}. Gün',
            style: TextStyle(
              fontFamily: 'Lora',
              color: tema.yaziRengi,
              fontWeight: FontWeight.bold,
              fontSize: 16.5,
            ),
          ),
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: _tamamlandi ? _sonucEkrani(tema, dil) : _soruEkrani(tema, dil),
            ),
          ),
        ),
      ),
    );
  }

  Widget _soruEkrani(ModernTema tema, String dil) {
    final soru = _sorular[_aktifIdx];
    final rutbe = kIlimRutbeleri[(soru.seviye - 1).clamp(0, kIlimRutbeleri.length - 1)];
    final harfler = const ['A', 'B', 'C', 'D'];

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
      children: [
        // Üst İlerleme Kartı
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            color: tema.kartRengi,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: rutbe.renk.withValues(alpha: 0.45)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                    decoration: BoxDecoration(
                      color: rutbe.renk.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${rutbe.ad(dil)} • ${soru.konuTr}',
                      style: TextStyle(
                        color: rutbe.renk,
                        fontWeight: FontWeight.bold,
                        fontSize: 11.5,
                      ),
                    ),
                  ),
                  Text(
                    'Soru ${_aktifIdx + 1} / ${_sorular.length}',
                    style: TextStyle(
                      color: tema.yaziRengi,
                      fontWeight: FontWeight.bold,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: (_aktifIdx + 1) / _sorular.length,
                  minHeight: 7,
                  backgroundColor: tema.arkaPlan.withValues(alpha: 0.4),
                  valueColor: AlwaysStoppedAnimation<Color>(rutbe.renk),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Soru Metni Kartı
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: tema.kartRengi,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: tema.vurguAltin.withValues(alpha: 0.42), width: 1.2),
          ),
          child: Text(
            soru.soruTr,
            style: TextStyle(
              fontFamily: 'Lora',
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: tema.yaziRengi,
              height: 1.45,
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Şıklar
        for (int i = 0; i < soru.seceneklerTr.length; i++) ...[
          Builder(
            builder: (_) {
              Color cerceve = tema.vurguAltin.withValues(alpha: 0.25);
              Color arka = tema.kartRengi;
              IconData? ikon;
              if (_cevapVerildi) {
                if (i == soru.dogruIndex) {
                  cerceve = const Color(0xFF2ECC71);
                  arka = const Color(0xFF2ECC71).withValues(alpha: 0.2);
                  ikon = Icons.check_circle_rounded;
                } else if (i == _secilenIdx) {
                  cerceve = const Color(0xFFE74C3C);
                  arka = const Color(0xFFE74C3C).withValues(alpha: 0.2);
                  ikon = Icons.cancel_rounded;
                }
              }
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: _cevapVerildi ? null : () => _secenekSec(i),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                      decoration: BoxDecoration(
                        color: arka,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: cerceve,
                          width: _cevapVerildi && (i == soru.dogruIndex || i == _secilenIdx)
                              ? 1.8
                              : 1.0,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 30,
                            height: 30,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: tema.vurguAltin.withValues(alpha: 0.16),
                              border: Border.all(color: cerceve),
                            ),
                            child: Text(
                              harfler[i],
                              style: TextStyle(
                                color: tema.vurguAltin,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              soru.seceneklerTr[i],
                              style: TextStyle(
                                color: tema.yaziRengi,
                                fontWeight: FontWeight.w600,
                                fontSize: 13.5,
                              ),
                            ),
                          ),
                          if (ikon != null)
                            Icon(
                              ikon,
                              color: i == soru.dogruIndex
                                  ? const Color(0xFF2ECC71)
                                  : const Color(0xFFE74C3C),
                              size: 22,
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ],

        if (_cevapVerildi) ...[
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: (_secilenIdx == soru.dogruIndex
                      ? const Color(0xFF2ECC71)
                      : const Color(0xFFE74C3C))
                  .withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: (_secilenIdx == soru.dogruIndex
                        ? const Color(0xFF2ECC71)
                        : const Color(0xFFE74C3C))
                    .withValues(alpha: 0.5),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _secilenIdx == soru.dogruIndex
                      ? 'Tebrikler, Doğru Cevap!'
                      : 'Doğru Cevap: ${soru.seceneklerTr[soru.dogruIndex]}',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13.5,
                    color: _secilenIdx == soru.dogruIndex
                        ? const Color(0xFF2ECC71)
                        : const Color(0xFFE74C3C),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  soru.aciklamaTr,
                  style: TextStyle(
                    color: tema.yaziRengi.withValues(alpha: 0.92),
                    fontSize: 12.5,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: tema.vurguAltin,
              foregroundColor: tema.arkaPlan,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
            ),
            onPressed: _sonraki,
            icon: Icon(
              _aktifIdx + 1 == _sorular.length
                  ? Icons.emoji_events_rounded
                  : Icons.arrow_forward_rounded,
              size: 20,
            ),
            label: Text(
              _aktifIdx + 1 == _sorular.length
                  ? 'Yolculuk Sonucunu Gör'
                  : 'Sonraki Soruya Geç',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
          ),
        ],
      ],
    );
  }

  Widget _sonucEkrani(ModernTema tema, String dil) {
    final rutbe = _guncelDurum.rutbe;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 30),
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 26),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                tema.kartRengi,
                rutbe.renk.withValues(alpha: 0.18),
              ],
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: tema.vurguAltin, width: 1.5),
          ),
          child: Column(
            children: [
              Container(
                width: 78,
                height: 78,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: rutbe.renk.withValues(alpha: 0.2),
                  border: Border.all(color: rutbe.renk, width: 2.2),
                ),
                child: Icon(rutbe.ikon, color: rutbe.renk, size: 40),
              ),
              const SizedBox(height: 14),
              if (_rutbeAtlandi) ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: tema.vurguAltin,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    '🎉 YENİ RÜTBE: ${rutbe.ad(dil).toUpperCase()}',
                    style: TextStyle(
                      color: tema.arkaPlan,
                      fontWeight: FontWeight.w800,
                      fontSize: 11.5,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
              ],
              Text(
                widget.pratikModu
                    ? 'Pratik Turu Tamamlandı!'
                    : 'Günün İlim Yolculuğu Tamamlandı!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Lora',
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: tema.yaziRengi,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '$_dogruSayisi / ${_sorular.length}',
                style: TextStyle(
                  fontFamily: 'Lora',
                  fontSize: 42,
                  fontWeight: FontWeight.w900,
                  color: tema.vurguAltin,
                ),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFFF6D00).withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFFF9100).withValues(alpha: 0.65)),
                ),
                child: Text(
                  '🔥 Güncel Seri: ${_guncelDurum.mevcutSeri}. Gün  •  Rütbe: ${rutbe.ad(dil)}',
                  style: const TextStyle(
                    color: Color(0xFFFF9100),
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Toplam ${_guncelDurum.toplamCozulenGun} gün tamamlandı. Yarın yeni 3 soruyla serini koruyup rütbeni yükseltmeye devam et!',
                textAlign: TextAlign.center,
                style: TextStyle(color: tema.ikincilYazi, fontSize: 12.5, height: 1.4),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: tema.vurguAltin,
            foregroundColor: tema.arkaPlan,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
          onPressed: () => Navigator.pop(context, _guncelDurum),
          icon: const Icon(Icons.check_rounded, size: 20),
          label: const Text(
            'Oyun Alanına Dön',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5),
          ),
        ),
      ],
    );
  }
}
