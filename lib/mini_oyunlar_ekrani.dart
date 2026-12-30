import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'translations_and_logo.dart';
import 'web_shim_io.dart' if (dart.library.js_interop) 'package:web/web.dart' as web;
import 'zikirmatik_ve_esmaul_husna.dart';

// ============================================================================
// MİNİ OYUNLAR REKOR KALICI HAFIZA SERVİSİ
// ============================================================================

class MiniOyunRekorServisi {
  static const String _esmaRekorKey = 'vakti_beraat_esma_oyun_rekor_v1';
  static const String _ayetSureRekorKey = 'vakti_beraat_ayet_sure_rekor_v1';
  static SharedPreferences? _prefs;

  static Future<void> baslat() async {
    try {
      _prefs ??= await SharedPreferences.getInstance();
    } catch (_) {}
  }

  static int _rekorOku(String key) {
    try {
      final sp = _prefs?.getInt(key);
      if (sp != null) return sp;
      final ls = int.tryParse(web.window.localStorage.getItem(key) ?? '');
      if (ls != null) return ls;
    } catch (_) {}
    return 0;
  }

  static int _rekorGuncelle(String key, int yeniSkor) {
    final mevcut = _rekorOku(key);
    if (yeniSkor > mevcut) {
      try {
        _prefs?.setInt(key, yeniSkor);
      } catch (_) {}
      try {
        web.window.localStorage.setItem(key, '$yeniSkor');
      } catch (_) {}
      return yeniSkor;
    }
    return mevcut;
  }

  static int esmaRekorGetir() => _rekorOku(_esmaRekorKey);
  static int esmaRekorKaydet(int skor) => _rekorGuncelle(_esmaRekorKey, skor);

  static int ayetSureRekorGetir() => _rekorOku(_ayetSureRekorKey);
  static int ayetSureRekorKaydet(int skor) => _rekorGuncelle(_ayetSureRekorKey, skor);
}

// ============================================================================
// MİNİ OYUN 1: ESMAÜL HÜSNA EŞLEŞTİRME (30 SANİYE — 99 İSMİN TAMAMI)
// ============================================================================

class EsmaulHusnaEslestirmeEkrani extends StatefulWidget {
  final ModernTema tema;
  final String dil;

  const EsmaulHusnaEslestirmeEkrani({
    super.key,
    required this.tema,
    required this.dil,
  });

  @override
  State<EsmaulHusnaEslestirmeEkrani> createState() =>
      _EsmaulHusnaEslestirmeEkraniState();
}

class _EsmaulHusnaEslestirmeEkraniState
    extends State<EsmaulHusnaEslestirmeEkrani> {
  static const int _toplamSureSaniye = 30;

  final math.Random _rng = math.Random();
  late List<EsmaModel> _karisikDeste;
  int _mevcutIndex = 0;
  late List<EsmaModel> _mevcutSecenekler;
  int _dogruSecenekIndex = 0;

  int _kalanSaniye = _toplamSureSaniye;
  int _dogruSayisi = 0;
  int _yanlisSayisi = 0;
  int _enYuksekRekor = 0;
  bool _yeniRekor = false;
  bool _oyunBitti = false;

  int? _secilenIndex;
  bool _gecisBekliyor = false;
  Timer? _geriSayimTimer;
  Timer? _gecisTimer;

  @override
  void initState() {
    super.initState();
    _enYuksekRekor = MiniOyunRekorServisi.esmaRekorGetir();
    _yeniOyunBaslat();
  }

  @override
  void dispose() {
    _geriSayimTimer?.cancel();
    _gecisTimer?.cancel();
    super.dispose();
  }

  void _yeniOyunBaslat() {
    _geriSayimTimer?.cancel();
    _gecisTimer?.cancel();

    // 99 ismin tamamı her oyunda rastgele karıştırılır; aynı oyunda aynı isim tekrar çıkmaz
    _karisikDeste = List<EsmaModel>.from(k99EsmaulHusna)..shuffle(_rng);
    _mevcutIndex = 0;
    _kalanSaniye = _toplamSureSaniye;
    _dogruSayisi = 0;
    _yanlisSayisi = 0;
    _yeniRekor = false;
    _oyunBitti = false;
    _secilenIndex = null;
    _gecisBekliyor = false;
    _enYuksekRekor = MiniOyunRekorServisi.esmaRekorGetir();
    _soruSecenekleriniHazirla();

    _geriSayimTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_kalanSaniye <= 1) {
        timer.cancel();
        _oyunuBitir();
      } else {
        setState(() => _kalanSaniye--);
      }
    });
    if (mounted) setState(() {});
  }

  void _soruSecenekleriniHazirla() {
    final dogru = _karisikDeste[_mevcutIndex];
    final yanlisAdaylar = k99EsmaulHusna.where((e) => e.sira != dogru.sira).toList()
      ..shuffle(_rng);
    final secenekler = <EsmaModel>[dogru, yanlisAdaylar[0], yanlisAdaylar[1]]..shuffle(_rng);
    _mevcutSecenekler = secenekler;
    _dogruSecenekIndex = secenekler.indexWhere((e) => e.sira == dogru.sira);
  }

  void _secenekDokun(int index) {
    if (_oyunBitti || _gecisBekliyor) return;
    final dogruMu = index == _dogruSecenekIndex;
    if (dogruMu) {
      HapticFeedback.lightImpact();
    } else {
      HapticFeedback.vibrate();
    }

    setState(() {
      _secilenIndex = index;
      _gecisBekliyor = true;
      if (dogruMu) {
        _dogruSayisi++;
      } else {
        _yanlisSayisi++;
      }
    });

    // Hızlı görsel geri bildirim (yeşil/kırmızı) sonrası beklemeden bir sonraki isme geç
    _gecisTimer?.cancel();
    _gecisTimer = Timer(const Duration(milliseconds: 220), () {
      if (!mounted || _oyunBitti) return;
      if (_mevcutIndex + 1 >= _karisikDeste.length) {
        _oyunuBitir();
      } else {
        setState(() {
          _mevcutIndex++;
          _secilenIndex = null;
          _gecisBekliyor = false;
          _soruSecenekleriniHazirla();
        });
      }
    });
  }

  void _oyunuBitir() {
    _geriSayimTimer?.cancel();
    _gecisTimer?.cancel();
    final oncekiRekor = MiniOyunRekorServisi.esmaRekorGetir();
    final guncelRekor = MiniOyunRekorServisi.esmaRekorKaydet(_dogruSayisi);
    HapticFeedback.heavyImpact();
    if (!mounted) return;
    setState(() {
      _kalanSaniye = 0;
      _oyunBitti = true;
      _enYuksekRekor = guncelRekor;
      _yeniRekor = _dogruSayisi > oncekiRekor && _dogruSayisi > 0;
    });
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
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: tema.vurguAltin),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          Ceviri.sec(
            dil,
            tr: 'Esmaül Hüsna Eşleştirme',
            en: 'Asma-ul Husna Match (30s)',
          ),
          style: TextStyle(
            fontFamily: 'Lora',
            color: tema.yaziRengi,
            fontWeight: FontWeight.bold,
            fontSize: 16.5,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: tema.vurguAltin.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: tema.vurguAltin.withValues(alpha: 0.5)),
                ),
                child: Text(
                  '🏆 $_enYuksekRekor',
                  style: TextStyle(
                    color: tema.vurguAltin,
                    fontWeight: FontWeight.bold,
                    fontSize: 12.5,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 660),
            child: _oyunBitti ? _sonucEkrani(tema, dil) : _oyunEkrani(tema, dil),
          ),
        ),
      ),
    );
  }

  Widget _oyunEkrani(ModernTema tema, String dil) {
    final esma = _karisikDeste[_mevcutIndex];
    final kritikSure = _kalanSaniye <= 5;
    final sureRengi = kritikSure ? const Color(0xFFFF5252) : tema.vurguAltin;

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Üst Sayaç ve Skor Çubuğu
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(
              color: tema.kartRengi,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: kritikSure
                    ? const Color(0xFFFF5252)
                    : tema.vurguAltin.withValues(alpha: 0.35),
                width: kritikSure ? 1.6 : 1.0,
              ),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.timer_rounded, color: sureRengi, size: 20),
                        const SizedBox(width: 6),
                        Text(
                          '$_kalanSaniye sn',
                          style: TextStyle(
                            color: sureRengi,
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFF2ECC71).withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: const Color(0xFF2ECC71).withValues(alpha: 0.5),
                        ),
                      ),
                      child: Text(
                        '✓ $_dogruSayisi Doğru',
                        style: const TextStyle(
                          color: Color(0xFF2ECC71),
                          fontWeight: FontWeight.bold,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                    Text(
                      '${_mevcutIndex + 1} / 99',
                      style: TextStyle(
                        color: tema.ikincilYazi,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 9),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: _kalanSaniye / _toplamSureSaniye,
                    minHeight: 7,
                    backgroundColor: tema.arkaPlan.withValues(alpha: 0.45),
                    valueColor: AlwaysStoppedAnimation<Color>(sureRengi),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Orta Esma Kartı (Arapça + Türkçe Okunuş)
          Expanded(
            flex: 4,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    tema.kartRengi,
                    tema.vurguAltin.withValues(alpha: 0.14),
                  ],
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: tema.vurguAltin.withValues(alpha: 0.55),
                  width: 1.4,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.18),
                    blurRadius: 14,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'ESMAÜL HÜSNA',
                    style: TextStyle(
                      color: tema.vurguAltin.withValues(alpha: 0.85),
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.4,
                    ),
                  ),
                  const SizedBox(height: 10),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      esma.arapca,
                      textDirection: TextDirection.rtl,
                      style: TextStyle(
                        fontFamily: 'Amiri',
                        fontSize: 52,
                        fontWeight: FontWeight.bold,
                        color: tema.yumusakAltin,
                        height: 1.3,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    esma.okunus,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Lora',
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: tema.yaziRengi,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    Ceviri.sec(
                      dil,
                      tr: 'Doğru Türkçe manayı seçin',
                      en: 'Choose the matching meaning',
                    ),
                    style: TextStyle(color: tema.ikincilYazi, fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),

          // 3 Türkçe Mana Seçeneği
          for (int i = 0; i < _mevcutSecenekler.length; i++) ...[
            Builder(
              builder: (_) {
                final secenek = _mevcutSecenekler[i];
                Color arka = tema.kartRengi;
                Color cerceve = tema.vurguAltin.withValues(alpha: 0.32);
                IconData? ikon;
                if (_secilenIndex != null) {
                  if (i == _dogruSecenekIndex) {
                    arka = const Color(0xFF2ECC71).withValues(alpha: 0.24);
                    cerceve = const Color(0xFF2ECC71);
                    ikon = Icons.check_circle_rounded;
                  } else if (i == _secilenIndex) {
                    arka = const Color(0xFFE74C3C).withValues(alpha: 0.24);
                    cerceve = const Color(0xFFE74C3C);
                    ikon = Icons.cancel_rounded;
                  }
                }
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => _secenekDokun(i),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 140),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(
                          color: arka,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: cerceve,
                            width: _secilenIndex != null &&
                                    (i == _dogruSecenekIndex || i == _secilenIndex)
                                ? 2.0
                                : 1.0,
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                secenek.anlamTr,
                                style: TextStyle(
                                  color: tema.yaziRengi,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  height: 1.35,
                                ),
                              ),
                            ),
                            if (ikon != null) ...[
                              const SizedBox(width: 8),
                              Icon(
                                ikon,
                                color: i == _dogruSecenekIndex
                                    ? const Color(0xFF2ECC71)
                                    : const Color(0xFFE74C3C),
                                size: 22,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _sonucEkrani(ModernTema tema, String dil) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 30),
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 28),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                tema.kartRengi,
                tema.vurguAltin.withValues(alpha: 0.16),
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
                  color: tema.vurguAltin.withValues(alpha: 0.18),
                  border: Border.all(color: tema.vurguAltin, width: 2),
                ),
                child: Icon(
                  _yeniRekor ? Icons.emoji_events_rounded : Icons.auto_awesome_rounded,
                  color: tema.vurguAltin,
                  size: 40,
                ),
              ),
              const SizedBox(height: 14),
              if (_yeniRekor) ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: tema.vurguAltin,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '🎉 YENİ REKOR!',
                    style: TextStyle(
                      color: tema.arkaPlan,
                      fontWeight: FontWeight.w900,
                      fontSize: 11.5,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
              ],
              Text(
                'Süre Doldu!',
                style: TextStyle(
                  fontFamily: 'Lora',
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: tema.yaziRengi,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                '30 saniyede $_dogruSayisi doğru bildin!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: tema.vurguAltin,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'En Yüksek Rekorun: $_enYuksekRekor',
                style: TextStyle(
                  color: tema.yaziRengi,
                  fontSize: 14.5,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Toplam ${_dogruSayisi + _yanlisSayisi} isim görüldü • $_dogruSayisi doğru, $_yanlisSayisi yanlış',
                style: TextStyle(color: tema.ikincilYazi, fontSize: 12),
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
          onPressed: _yeniOyunBaslat,
          icon: const Icon(Icons.replay_rounded, size: 20),
          label: const Text(
            'Tekrar Oyna',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
          ),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            side: BorderSide(color: tema.vurguAltin.withValues(alpha: 0.55)),
            foregroundColor: tema.vurguAltin,
            padding: const EdgeInsets.symmetric(vertical: 13),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back_rounded, size: 18),
          label: const Text(
            'Oyun Alanına Dön',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          ),
        ),
      ],
    );
  }
}

// ============================================================================
// MİNİ OYUN 2: AYET / SURE TAHMİNİ (36 SEÇKİN VE DOĞRULANMIŞ AYET HAVUZU)
// ============================================================================

class AyetSureSoruModel {
  final int id;
  final String arapca;
  final String mealTr;
  final String dogruSure;
  final String ayetRef;
  final List<String> celdiriciSureler;

  const AyetSureSoruModel({
    required this.id,
    required this.arapca,
    required this.mealTr,
    required this.dogruSure,
    required this.ayetRef,
    required this.celdiriciSureler,
  });
}

const List<AyetSureSoruModel> kAyetSureTahminHavuzu = [
  AyetSureSoruModel(
    id: 1,
    arapca: 'إِيَّاكَ نَعْبُدُ وَإِيَّاكَ نَسْتَعِينُ',
    mealTr: '“Yalnız sana ibadet ederiz ve yalnız senden yardım dileriz.”',
    dogruSure: 'Fâtiha',
    ayetRef: 'Fâtiha Suresi, 5. Ayet',
    celdiriciSureler: ['Bakara', 'İhlâs'],
  ),
  AyetSureSoruModel(
    id: 2,
    arapca: 'اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ الْحَيُّ الْقَيُّومُ ۚ لَا تَأْخُذُهُ سِنَةٌ وَلَا نَوْمٌ',
    mealTr: '“Allah, kendisinden başka hiçbir ilah olmayandır. Diridir, kayyumdur. O’nu ne bir uyuklama tutabilir, ne de bir uyku.”',
    dogruSure: 'Bakara',
    ayetRef: 'Bakara Suresi, 255. Ayet (Âyetü’l-Kürsî)',
    celdiriciSureler: ['Âl-i İmrân', 'Haşr'],
  ),
  AyetSureSoruModel(
    id: 3,
    arapca: 'لَا يُكَلِّفُ اللَّهُ نَفْسًا إِلَّا وُسْعَهَا',
    mealTr: '“Allah, bir kimseyi ancak gücünün yettiği şeyle yükümlü kılar.”',
    dogruSure: 'Bakara',
    ayetRef: 'Bakara Suresi, 286. Ayet',
    celdiriciSureler: ['Nisâ', 'En’âm'],
  ),
  AyetSureSoruModel(
    id: 4,
    arapca: 'وَاعْتَصِمُوا بِحَبْلِ اللَّهِ جَمِيعًا وَلَا تَفَرَّقُوا',
    mealTr: '“Hep birlikte Allah’ın ipine (Kur’an’a) sımsıkı sarılın. Parçalanıp bölünmeyin.”',
    dogruSure: 'Âl-i İmrân',
    ayetRef: 'Âl-i İmrân Suresi, 103. Ayet',
    celdiriciSureler: ['Mâide', 'Hucurât'],
  ),
  AyetSureSoruModel(
    id: 5,
    arapca: 'إِنَّ اللَّهَ يَأْمُرُكُمْ أَن تُؤَدُّوا الْأَمَانَاتِ إِلَىٰ أَهْلِهَا',
    mealTr: '“Allah, size emanetleri mutlaka ehline vermenizi ve insanlar arasında hükmettiğiniz zaman adaletle hükmetmenizi emreder.”',
    dogruSure: 'Nisâ',
    ayetRef: 'Nisâ Suresi, 58. Ayet',
    celdiriciSureler: ['Mâide', 'Nahl'],
  ),
  AyetSureSoruModel(
    id: 6,
    arapca: 'قُلْ إِنَّ صَلَاتِي وَنُسُكِي وَمَحْيَايَ وَمَمَاتِي لِلَّهِ رَبِّ الْعَالَمِينَ',
    mealTr: '“De ki: Şüphesiz benim namazım da, diğer ibadetlerim de, yaşamam da, ölümüm de âlemlerin Rabbi Allah içindir.”',
    dogruSure: 'En’âm',
    ayetRef: 'En’âm Suresi, 162. Ayet',
    celdiriciSureler: ['A’râf', 'Yûnus'],
  ),
  AyetSureSoruModel(
    id: 7,
    arapca: 'رَبَّنَا ظَلَمْنَا أَنفُسَنَا وَإِن لَّمْ تَغْفِرْ لَنَا وَتَرْحَمْنَا لَنَكُونَنَّ مِنَ الْخَاسِرِينَ',
    mealTr: '“Rabbimiz! Biz kendimize zulmettik. Eğer bizi bağışlamaz ve bize acımazsan mutlaka ziyan edenlerden oluruz.”',
    dogruSure: 'A’râf',
    ayetRef: 'A’râf Suresi, 23. Ayet',
    celdiriciSureler: ['Hûd', 'Enbiyâ'],
  ),
  AyetSureSoruModel(
    id: 8,
    arapca: 'حَسْبِيَ اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ ۖ عَلَيْهِ تَوَكَّلْتُ وَهُوَ رَبُّ الْعَرْشِ الْعَظِيمِ',
    mealTr: '“Bana Allah yeter. O’ndan başka hiçbir ilah yoktur. Ben ancak O’na tevekkül ettim. O, yüce Arş’ın sahibidir.”',
    dogruSure: 'Tevbe',
    ayetRef: 'Tevbe Suresi, 129. Ayet',
    celdiriciSureler: ['Enfâl', 'Zümer'],
  ),
  AyetSureSoruModel(
    id: 9,
    arapca: 'أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ',
    mealTr: '“Bilesiniz ki, kalpler ancak Allah’ı anmakla huzur bulur.”',
    dogruSure: 'Ra’d',
    ayetRef: 'Ra’d Suresi, 28. Ayet',
    celdiriciSureler: ['İbrâhîm', 'Ankebût'],
  ),
  AyetSureSoruModel(
    id: 10,
    arapca: 'لَئِن شَكَرْتُمْ لَأَزِيدَنَّكُمْ',
    mealTr: '“Eğer şükrederseniz, elbette size (nimetimi) artırırım.”',
    dogruSure: 'İbrâhîm',
    ayetRef: 'İbrâhîm Suresi, 7. Ayet',
    celdiriciSureler: ['Nahl', 'Lokmân'],
  ),
  AyetSureSoruModel(
    id: 11,
    arapca: 'إِنَّ اللَّهَ يَأْمُرُ بِالْعَدْلِ وَالْإِحْسَانِ وَإِيتَاءِ ذِي الْقُرْبَىٰ',
    mealTr: '“Şüphesiz Allah, adaleti, iyilik yapmayı, yakınlara yardım etmeyi emreder.”',
    dogruSure: 'Nahl',
    ayetRef: 'Nahl Suresi, 90. Ayet',
    celdiriciSureler: ['İsrâ', 'Nisâ'],
  ),
  AyetSureSoruModel(
    id: 12,
    arapca: 'وَقَضَىٰ رَبُّكَ أَلَّا تَعْبُدُوا إِلَّا إِيَّاهُ وَبِالْوَالِدَيْنِ إِحْسَانًا',
    mealTr: '“Rabbin, sadece kendisine kulluk etmenizi ve anne babanıza iyi davranmanızı kesin olarak emretti.”',
    dogruSure: 'İsrâ',
    ayetRef: 'İsrâ Suresi, 23. Ayet',
    celdiriciSureler: ['Lokmân', 'Ahkâf'],
  ),
  AyetSureSoruModel(
    id: 13,
    arapca: 'رَبَّنَا آتِنَا مِن لَّدُنكَ رَحْمَةً وَهَيِّئْ لَنَا مِنْ أَمْرِنَا رَشَدًا',
    mealTr: '“Ey Rabbimiz! Bize katından bir rahmet ver ve içinde bulunduğumuz şu durumda bize kurtuluş ve doğruluğa ulaşmayı kolaylaştır.”',
    dogruSure: 'Kehf',
    ayetRef: 'Kehf Suresi, 10. Ayet',
    celdiriciSureler: ['Meryem', 'Tâhâ'],
  ),
  AyetSureSoruModel(
    id: 14,
    arapca: 'رَبِّ اشْرَحْ لِي صَدْرِي وَيَسِّرْ لِي أَمْرِي',
    mealTr: '“Ey Rabbim! Göğsüme genişlik ver ve işimi bana kolaylaştır.”',
    dogruSure: 'Tâhâ',
    ayetRef: 'Tâhâ Suresi, 25–26. Ayetler',
    celdiriciSureler: ['İnşirâh', 'Kasas'],
  ),
  AyetSureSoruModel(
    id: 15,
    arapca: 'لَا إِلَٰهَ إِلَّا أَنتَ سُبْحَانَكَ إِنِّي كُنتُ مِنَ الظَّالِمِينَ',
    mealTr: '“Senden başka hiçbir ilah yoktur. Seni eksikliklerden uzak tutarım. Ben gerçekten nefsine zulmedenlerden oldum.”',
    dogruSure: 'Enbiyâ',
    ayetRef: 'Enbiyâ Suresi, 87. Ayet',
    celdiriciSureler: ['Yûnus', 'Sâffât'],
  ),
  AyetSureSoruModel(
    id: 16,
    arapca: 'قَدْ أَفْلَحَ الْمُؤْمِنُونَ ۝ الَّذِينَ هُمْ فِي صَلَاتِهِمْ خَاشِعُونَ',
    mealTr: '“Müminler gerçekten kurtuluşa ermişlerdir. Onlar ki, namazlarında derin saygı (huşû) içindedirler.”',
    dogruSure: 'Mü’minûn',
    ayetRef: 'Mü’minûn Suresi, 1–2. Ayetler',
    celdiriciSureler: ['Meâric', 'Hucurât'],
  ),
  AyetSureSoruModel(
    id: 17,
    arapca: 'اللَّهُ نُورُ السَّمَاوَاتِ وَالْأَرْضِ',
    mealTr: '“Allah, göklerin ve yerin nurudur.”',
    dogruSure: 'Nûr',
    ayetRef: 'Nûr Suresi, 35. Ayet',
    celdiriciSureler: ['Hadîd', 'Fâtır'],
  ),
  AyetSureSoruModel(
    id: 18,
    arapca: 'رَبَّنَا هَبْ لَنَا مِنْ أَزْوَاجِنَا وَذُرِّيَّاتِنَا قُرَّةَ أَعْيُنٍ',
    mealTr: '“Ey Rabbimiz! Eşlerimizi ve çocuklarımızı bize göz aydınlığı kıl ve bizi Allah’a karşı gelmekten sakınanlara önder eyle.”',
    dogruSure: 'Furkân',
    ayetRef: 'Furkân Suresi, 74. Ayet',
    celdiriciSureler: ['İbrâhîm', 'Âl-i İmrân'],
  ),
  AyetSureSoruModel(
    id: 19,
    arapca: 'وَالَّذِينَ جَاهَدُوا فِينَا لَنَهْدِيَنَّهُمْ سُبُلَنَا',
    mealTr: '“Bizim uğrumuzda cihad edenler (çaba gösterenler) var ya, biz onları mutlaka yollarımıza ileteceğiz.”',
    dogruSure: 'Ankebût',
    ayetRef: 'Ankebût Suresi, 69. Ayet',
    celdiriciSureler: ['Muhammed', 'Fetih'],
  ),
  AyetSureSoruModel(
    id: 20,
    arapca: 'يَا بُنَيَّ أَقِمِ الصَّلَاةَ وَأْمُرْ بِالْمَعْرُوفِ وَانْهَ عَنِ الْمُنكَرِ وَاصْبِرْ عَلَىٰ مَا أَصَابَكَ',
    mealTr: '“Yavrum! Namazı dosdoğru kıl, iyiliği emret, kötülükten alıkoy ve başına gelen musibetlere karşı sabırlı ol.”',
    dogruSure: 'Lokmân',
    ayetRef: 'Lokmân Suresi, 17. Ayet',
    celdiriciSureler: ['Yûsuf', 'Ahkâf'],
  ),
  AyetSureSoruModel(
    id: 21,
    arapca: 'إِنَّ اللَّهَ وَمَلَائِكَتَهُ يُصَلُّونَ عَلَى النَّبِيِّ ۚ يَا أَيُّهَا الَّذِينَ آمَنُوا صَلُّوا عَلَيْهِ وَسَلِّمُوا تَسْلِيمًا',
    mealTr: '“Şüphesiz Allah ve melekleri Peygamber’e salât ediyorlar. Ey iman edenler! Siz de ona salât edin, selâm edin.”',
    dogruSure: 'Ahzâb',
    ayetRef: 'Ahzâb Suresi, 56. Ayet',
    celdiriciSureler: ['Fetih', 'Hucurât'],
  ),
  AyetSureSoruModel(
    id: 22,
    arapca: 'سَلَامٌ قَوْلًا مِّن رَّبٍّ رَّحِيمٍ',
    mealTr: '“Çok merhametli olan Rab’den bir söz olarak (onlara) ‘Selâm’ vardır.”',
    dogruSure: 'Yâsîn',
    ayetRef: 'Yâsîn Suresi, 58. Ayet',
    celdiriciSureler: ['Vâkıa', 'Rahmân'],
  ),
  AyetSureSoruModel(
    id: 23,
    arapca: 'قُلْ يَا عِبَادِيَ الَّذِينَ أَسْرَفُوا عَلَىٰ أَنفُسِهِمْ لَا تَقْنَطُوا مِن رَّحْمَةِ اللَّهِ',
    mealTr: '“De ki: Ey kendilerinin aleyhine aşırı giden kullarım! Allah’ın rahmetinden ümidinizi kesmeyin.”',
    dogruSure: 'Zümer',
    ayetRef: 'Zümer Suresi, 53. Ayet',
    celdiriciSureler: ['Mü’min', 'Fussilet'],
  ),
  AyetSureSoruModel(
    id: 24,
    arapca: 'إِنَّمَا الْمُؤْمِنُونَ إِخْوَةٌ فَأَصْلِحُوا بَيْنَ أَخَوَيْكُمْ',
    mealTr: '“Müminler ancak kardeştirler. Öyleyse kardeşlerinizin arasını düzeltin.”',
    dogruSure: 'Hucurât',
    ayetRef: 'Hucurât Suresi, 10. Ayet',
    celdiriciSureler: ['Fetih', 'Mücâdele'],
  ),
  AyetSureSoruModel(
    id: 25,
    arapca: 'فَبِأَيِّ آلَاءِ رَبِّكُمَا تُكَذِّبَانِ',
    mealTr: '“O hâlde, Rabbinizin hangi nimetlerini yalanlıyorsunuz?”',
    dogruSure: 'Rahmân',
    ayetRef: 'Rahmân Suresi, 13. Ayet',
    celdiriciSureler: ['Vâkıa', 'Mürselât'],
  ),
  AyetSureSoruModel(
    id: 26,
    arapca: 'هُوَ اللَّهُ الَّذِي لَا إِلَٰهَ إِلَّا هُوَ ۖ عَالِمُ الْغَيْبِ وَالشَّهَادَةِ ۖ هُوَ الرَّحْمَٰنُ الرَّحِيمُ',
    mealTr: '“O, kendisinden başka hiçbir ilah bulunmayan Allah’tır. Gaybı da, görünen âlemi de bilendir. O, Rahmân’dır, Rahîm’dir.”',
    dogruSure: 'Haşr',
    ayetRef: 'Haşr Suresi, 22. Ayet',
    celdiriciSureler: ['Hadîd', 'Tegâbün'],
  ),
  AyetSureSoruModel(
    id: 27,
    arapca: 'تَبَارَكَ الَّذِي بِيَدِهِ الْمُلْكُ وَهُوَ عَلَىٰ كُلِّ شَيْءٍ قَدِيرٌ',
    mealTr: '“Hükümranlık elinde olan Allah, yücedir. O’nun her şeye hakkıyla gücü yeter.”',
    dogruSure: 'Mülk',
    ayetRef: 'Mülk Suresi, 1. Ayet',
    celdiriciSureler: ['Furkân', 'Nebe'],
  ),
  AyetSureSoruModel(
    id: 28,
    arapca: 'وَإِنَّكَ لَعَلَىٰ خُلُقٍ عَظِيمٍ',
    mealTr: '“Şüphesiz sen yüce bir ahlak üzeresin.”',
    dogruSure: 'Kalem',
    ayetRef: 'Kalem Suresi, 4. Ayet',
    celdiriciSureler: ['Müzzemmil', 'Ahzâb'],
  ),
  AyetSureSoruModel(
    id: 29,
    arapca: 'وَلَسَوْفَ يُعْطِيكَ رَبُّكَ فَتَرْضَىٰ',
    mealTr: '“Rabbin sana mutlaka verecek, sen de hoşnut olacaksın.”',
    dogruSure: 'Duhâ',
    ayetRef: 'Duhâ Suresi, 5. Ayet',
    celdiriciSureler: ['İnşirâh', 'Leyl'],
  ),
  AyetSureSoruModel(
    id: 30,
    arapca: 'فَإِنَّ مَعَ الْعُسْرِ يُسْرًا ۝ إِنَّ مَعَ الْعُسْرِ يُسْرًا',
    mealTr: '“Elbette zorluğun yanında bir kolaylık vardır. Gerçekten, zorlukla beraber bir kolaylık daha vardır.”',
    dogruSure: 'İnşirâh',
    ayetRef: 'İnşirâh Suresi, 5–6. Ayetler',
    celdiriciSureler: ['Duhâ', 'Beled'],
  ),
  AyetSureSoruModel(
    id: 31,
    arapca: 'لَقَدْ خَلَقْنَا الْإِنسَانَ فِي أَحْسَنِ تَقْوِيمٍ',
    mealTr: '“Biz, gerçekten insanı en güzel bir biçimde yarattık.”',
    dogruSure: 'Tîn',
    ayetRef: 'Tîn Suresi, 4. Ayet',
    celdiriciSureler: ['Şems', 'Alak'],
  ),
  AyetSureSoruModel(
    id: 32,
    arapca: 'اقْرَأْ بِاسْمِ رَبِّكَ الَّذِي خَلَقَ',
    mealTr: '“Yaratan Rabbinin adıyla oku!”',
    dogruSure: 'Alak',
    ayetRef: 'Alak Suresi, 1. Ayet',
    celdiriciSureler: ['Müddessir', 'Kalem'],
  ),
  AyetSureSoruModel(
    id: 33,
    arapca: 'لَيْلَةُ الْقَدْرِ خَيْرٌ مِّنْ أَلْفِ شَهْرٍ',
    mealTr: '“Kadir gecesi bin aydan daha hayırlıdır.”',
    dogruSure: 'Kadir',
    ayetRef: 'Kadir Suresi, 3. Ayet',
    celdiriciSureler: ['Duhân', 'Fecr'],
  ),
  AyetSureSoruModel(
    id: 34,
    arapca: 'وَالْعَصْرِ ۝ إِنَّ الْإِنسَانَ لَفِي خُسْرٍ',
    mealTr: '“Asra (zamana) yemin olsun ki insan gerçekten ziyan içindedir.”',
    dogruSure: 'Asr',
    ayetRef: 'Asr Suresi, 1–2. Ayetler',
    celdiriciSureler: ['Tekâsür', 'Hümeze'],
  ),
  AyetSureSoruModel(
    id: 35,
    arapca: 'إِنَّا أَعْطَيْنَاكَ الْكَوْثَرَ',
    mealTr: '“Şüphesiz biz sana Kevser’i (bitmez tükenmez nimet ve hayrı) verdik.”',
    dogruSure: 'Kevser',
    ayetRef: 'Kevser Suresi, 1. Ayet',
    celdiriciSureler: ['Kureyş', 'Mâûn'],
  ),
  AyetSureSoruModel(
    id: 36,
    arapca: 'قُلْ هُوَ اللَّهُ أَحَدٌ ۝ اللَّهُ الصَّمَدُ',
    mealTr: '“De ki: O, Allah’tır, bir tektir. Allah Samed’dir (Her şey O’na muhtaçtır; O, hiçbir şeye muhtaç değildir).”',
    dogruSure: 'İhlâs',
    ayetRef: 'İhlâs Suresi, 1–2. Ayetler',
    celdiriciSureler: ['Kâfirûn', 'Felak'],
  ),
];

class AyetSureTahminiEkrani extends StatefulWidget {
  final ModernTema tema;
  final String dil;

  const AyetSureTahminiEkrani({
    super.key,
    required this.tema,
    required this.dil,
  });

  @override
  State<AyetSureTahminiEkrani> createState() => _AyetSureTahminiEkraniState();
}

class _AyetSureTahminiEkraniState extends State<AyetSureTahminiEkrani> {
  static const int _turSoruSayisi = 10;

  final math.Random _rng = math.Random();
  late List<AyetSureSoruModel> _turSorulari;
  int _mevcutIndex = 0;
  late List<String> _secenekler;
  int _dogruIndex = 0;

  int? _secilenIndex;
  bool _cevapVerildi = false;
  int _dogruSayisi = 0;
  int _enYuksekRekor = 0;
  bool _yeniRekor = false;
  bool _oyunBitti = false;
  Timer? _otoGecisTimer;

  @override
  void initState() {
    super.initState();
    _enYuksekRekor = MiniOyunRekorServisi.ayetSureRekorGetir();
    _yeniTurBaslat();
  }

  @override
  void dispose() {
    _otoGecisTimer?.cancel();
    super.dispose();
  }

  void _yeniTurBaslat() {
    _otoGecisTimer?.cancel();
    final tumu = List<AyetSureSoruModel>.from(kAyetSureTahminHavuzu)..shuffle(_rng);
    _turSorulari = tumu.take(_turSoruSayisi).toList();
    _mevcutIndex = 0;
    _dogruSayisi = 0;
    _secilenIndex = null;
    _cevapVerildi = false;
    _yeniRekor = false;
    _oyunBitti = false;
    _enYuksekRekor = MiniOyunRekorServisi.ayetSureRekorGetir();
    _secenekleriHazirla();
    if (mounted) setState(() {});
  }

  void _secenekleriHazirla() {
    final s = _turSorulari[_mevcutIndex];
    final liste = <String>[s.dogruSure, ...s.celdiriciSureler]..shuffle(_rng);
    _secenekler = liste;
    _dogruIndex = liste.indexOf(s.dogruSure);
  }

  void _sureSec(int idx) {
    if (_cevapVerildi || _oyunBitti) return;
    final dogruMu = idx == _dogruIndex;
    if (dogruMu) {
      HapticFeedback.lightImpact();
    } else {
      HapticFeedback.vibrate();
    }

    setState(() {
      _secilenIndex = idx;
      _cevapVerildi = true;
      if (dogruMu) _dogruSayisi++;
    });

    _otoGecisTimer?.cancel();
    _otoGecisTimer = Timer(const Duration(milliseconds: 900), () {
      if (!mounted || _oyunBitti) return;
      _sonrakiSoruyaGec();
    });
  }

  void _sonrakiSoruyaGec() {
    _otoGecisTimer?.cancel();
    if (_mevcutIndex + 1 >= _turSorulari.length) {
      final onceki = MiniOyunRekorServisi.ayetSureRekorGetir();
      final guncel = MiniOyunRekorServisi.ayetSureRekorKaydet(_dogruSayisi);
      HapticFeedback.heavyImpact();
      setState(() {
        _oyunBitti = true;
        _enYuksekRekor = guncel;
        _yeniRekor = _dogruSayisi > onceki && _dogruSayisi > 0;
      });
    } else {
      setState(() {
        _mevcutIndex++;
        _secilenIndex = null;
        _cevapVerildi = false;
        _secenekleriHazirla();
      });
    }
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
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: tema.vurguAltin),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          Ceviri.sec(
            dil,
            tr: 'Ayet / Sure Tahmini',
            en: 'Verse / Surah Guess',
          ),
          style: TextStyle(
            fontFamily: 'Lora',
            color: tema.yaziRengi,
            fontWeight: FontWeight.bold,
            fontSize: 16.5,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: tema.vurguAltin.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: tema.vurguAltin.withValues(alpha: 0.5)),
                ),
                child: Text(
                  '🏆 $_enYuksekRekor / $_turSoruSayisi',
                  style: TextStyle(
                    color: tema.vurguAltin,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 660),
            child: _oyunBitti ? _sonucEkrani(tema) : _oyunEkrani(tema),
          ),
        ),
      ),
    );
  }

  Widget _oyunEkrani(ModernTema tema) {
    final soru = _turSorulari[_mevcutIndex];

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
      children: [
        // İlerleme ve Skor Çubuğu
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            color: tema.kartRengi,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: tema.vurguAltin.withValues(alpha: 0.35)),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Ayet ${_mevcutIndex + 1} / $_turSoruSayisi',
                    style: TextStyle(
                      color: tema.yaziRengi,
                      fontWeight: FontWeight.bold,
                      fontSize: 13.5,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF2ECC71).withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: const Color(0xFF2ECC71).withValues(alpha: 0.5),
                      ),
                    ),
                    child: Text(
                      '✓ $_dogruSayisi Doğru',
                      style: const TextStyle(
                        color: Color(0xFF2ECC71),
                        fontWeight: FontWeight.bold,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 9),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: (_mevcutIndex + 1) / _turSoruSayisi,
                  minHeight: 7,
                  backgroundColor: tema.arkaPlan.withValues(alpha: 0.45),
                  valueColor: AlwaysStoppedAnimation<Color>(tema.vurguAltin),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // Orta Ayet Kartı (Arapça + Türkçe Meal)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                tema.kartRengi,
                tema.vurguAltin.withValues(alpha: 0.14),
              ],
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: tema.vurguAltin.withValues(alpha: 0.55),
              width: 1.4,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.18),
                blurRadius: 14,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            children: [
              Text(
                'BU AYET HANGİ SUREDE YER ALIR?',
                style: TextStyle(
                  color: tema.vurguAltin,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.0,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                soru.arapca,
                textAlign: TextAlign.center,
                textDirection: TextDirection.rtl,
                style: TextStyle(
                  fontFamily: 'Amiri',
                  fontSize: 28,
                  height: 1.85,
                  fontWeight: FontWeight.bold,
                  color: tema.yumusakAltin,
                ),
              ),
              const SizedBox(height: 14),
              Divider(color: tema.vurguAltin.withValues(alpha: 0.25)),
              const SizedBox(height: 12),
              Text(
                soru.mealTr,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Lora',
                  fontSize: 15.5,
                  height: 1.5,
                  fontStyle: FontStyle.italic,
                  color: tema.yaziRengi,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // 3 Sure Adı Seçeneği (Yan Yana Temiz 3'lü Düzen)
        Row(
          children: [
            for (int i = 0; i < _secenekler.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: Builder(
                  builder: (_) {
                    Color arka = tema.kartRengi;
                    Color cerceve = tema.vurguAltin.withValues(alpha: 0.4);
                    Color yazi = tema.yaziRengi;
                    if (_cevapVerildi) {
                      if (i == _dogruIndex) {
                        arka = const Color(0xFF2ECC71).withValues(alpha: 0.24);
                        cerceve = const Color(0xFF2ECC71);
                        yazi = const Color(0xFF2ECC71);
                      } else if (i == _secilenIndex) {
                        arka = const Color(0xFFE74C3C).withValues(alpha: 0.24);
                        cerceve = const Color(0xFFE74C3C);
                        yazi = const Color(0xFFE74C3C);
                      }
                    }
                    return Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => _sureSec(i),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 18),
                          decoration: BoxDecoration(
                            color: arka,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: cerceve,
                              width: _cevapVerildi && (i == _dogruIndex || i == _secilenIndex)
                                  ? 2.0
                                  : 1.2,
                            ),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _secenekler[i],
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: 'Lora',
                                  color: yazi,
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                'Suresi',
                                style: TextStyle(
                                  color: tema.ikincilYazi,
                                  fontSize: 10.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ],
        ),

        if (_cevapVerildi) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(
              color: (_secilenIndex == _dogruIndex
                      ? const Color(0xFF2ECC71)
                      : const Color(0xFFE74C3C))
                  .withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: (_secilenIndex == _dogruIndex
                        ? const Color(0xFF2ECC71)
                        : const Color(0xFFE74C3C))
                    .withValues(alpha: 0.55),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  _secilenIndex == _dogruIndex
                      ? Icons.check_circle_rounded
                      : Icons.info_outline_rounded,
                  color: _secilenIndex == _dogruIndex
                      ? const Color(0xFF2ECC71)
                      : const Color(0xFFE74C3C),
                  size: 20,
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    '${_secilenIndex == _dogruIndex ? 'Doğru!' : 'Doğru Cevap:'} ${soru.ayetRef}',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _secilenIndex == _dogruIndex
                          ? const Color(0xFF2ECC71)
                          : const Color(0xFFE74C3C),
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _sonucEkrani(ModernTema tema) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 30),
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 28),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                tema.kartRengi,
                tema.vurguAltin.withValues(alpha: 0.16),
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
                  color: tema.vurguAltin.withValues(alpha: 0.18),
                  border: Border.all(color: tema.vurguAltin, width: 2),
                ),
                child: Icon(
                  _yeniRekor ? Icons.emoji_events_rounded : Icons.menu_book_rounded,
                  color: tema.vurguAltin,
                  size: 40,
                ),
              ),
              const SizedBox(height: 14),
              if (_yeniRekor) ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: tema.vurguAltin,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '🎉 YENİ REKOR!',
                    style: TextStyle(
                      color: tema.arkaPlan,
                      fontWeight: FontWeight.w900,
                      fontSize: 11.5,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
              ],
              Text(
                'Ayet / Sure Tahmini Tamamlandı!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Lora',
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: tema.yaziRengi,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                '$_dogruSayisi / $_turSoruSayisi',
                style: TextStyle(
                  fontFamily: 'Lora',
                  fontSize: 44,
                  fontWeight: FontWeight.w900,
                  color: tema.vurguAltin,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'En Yüksek Rekorun: $_enYuksekRekor / $_turSoruSayisi',
                style: TextStyle(
                  color: tema.yaziRengi,
                  fontSize: 14.5,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Her yeni turda 36 seçkin ayet arasından rastgele 10 yeni ayet gelir.',
                textAlign: TextAlign.center,
                style: TextStyle(color: tema.ikincilYazi, fontSize: 12),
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
          onPressed: _yeniTurBaslat,
          icon: const Icon(Icons.replay_rounded, size: 20),
          label: const Text(
            'Tekrar Oyna',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
          ),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            side: BorderSide(color: tema.vurguAltin.withValues(alpha: 0.55)),
            foregroundColor: tema.vurguAltin,
            padding: const EdgeInsets.symmetric(vertical: 13),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back_rounded, size: 18),
          label: const Text(
            'Oyun Alanına Dön',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          ),
        ),
      ],
    );
  }
}
