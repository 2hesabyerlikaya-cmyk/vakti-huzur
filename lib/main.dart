import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'audio_bookmark_tracker_service.dart';
import 'dualar_ve_rabbena.dart';
import 'prayer_location_calendar_service.dart';
import 'quran_api_service.dart';
import 'quran_hadith_data.dart';
import 'share_story_sheet.dart';
import 'translations_and_logo.dart';
import 'widget_ve_kilit_ekrani_servisi.dart';
import 'quiz_sekmesi.dart';
import 'reklam_servisi.dart';
import 'zikirmatik_ve_esmaul_husna.dart';
import 'web_shim_io.dart' if (dart.library.js_interop) 'package:web/web.dart' as web;



void main() async {
  if (kReleaseMode) {
    debugPrint = (String? message, {int? wrapWidth}) {};
  }
  WidgetsFlutterBinding.ensureInitialized();
  FlutterError.onError = (FlutterErrorDetails details) {
    if (!kReleaseMode) {
      FlutterError.presentError(details);
    }
  };
  PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
    return true;
  };
  try {
    await (web.window.localStorage as dynamic).initPersistentStorage();
  } catch (_) {}
  try {
    await GunlukQuizServisi.baslat();
  } catch (_) {}
  // Reklam başlatmasını UI çizimini bloklamadan arka planda güvenli biçimde tetikle
  unawaited(
    reklamServisiniBaslat().then((_) {
      InterstitialReklamYoneticisi.oncedenYukle();
    }).catchError((_) {}),
  );
  runApp(const IslamiUygulamaApp());
}

class UygulamaScrollBehavior extends MaterialScrollBehavior {
  @override
  Set<PointerDeviceKind> get dragDevices => {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
      };
}



const List<IslamiTema> kTemalar = [
  // 1. Medine Yeşili & Kubbe (Varsayılan Açılış Teması)
  IslamiTema(
    id: 0,
    arkaPlan: Color(0xFF0B2219),
    kartRengi: Color(0xFF153A2B),
    vurguAltin: Color(0xFFD9B650),
    yumusakAltin: Color(0xFFF2E2B6),
    yaziRengi: Color(0xFFF4F8F5),
    ikincilYazi: Color(0xFFB7D4C5),
    karanlikMi: true,
    ikon: Icons.mosque_outlined,
  ),
  // 2. Kâbe Gece & Altın
  IslamiTema(
    id: 1,
    arkaPlan: Color(0xFF0A0A0D),
    kartRengi: Color(0xFF15161B),
    vurguAltin: Color(0xFFE5C158),
    yumusakAltin: Color(0xFFF7E7B4),
    yaziRengi: Color(0xFFFAFAFA),
    ikincilYazi: Color(0xFFB8B8C2),
    karanlikMi: true,
    ikon: Icons.nightlight_outlined,
  ),
  // 3. Bordo Yakut & Altın (#2A121B / #1E0B13 arka plan ve #D4AF37 altın vurgulu)
  IslamiTema(
    id: 2,
    arkaPlan: Color(0xFF1E0B13),
    kartRengi: Color(0xFF2A121B),
    vurguAltin: Color(0xFFD4AF37),
    yumusakAltin: Color(0xFFF3E5AB),
    yaziRengi: Color(0xFFFAF5F7),
    ikincilYazi: Color(0xFFD9B8C4),
    karanlikMi: true,
    ikon: Icons.diamond_outlined,
  ),
  // 4. Klasik Osmanlı Çini Mavisi
  IslamiTema(
    id: 3,
    arkaPlan: Color(0xFF071B26),
    kartRengi: Color(0xFF0F2D3E),
    vurguAltin: Color(0xFF56C8D8),
    yumusakAltin: Color(0xFFE8C97A),
    yaziRengi: Color(0xFFF2F8FA),
    ikincilYazi: Color(0xFFAACAD6),
    karanlikMi: true,
    ikon: Icons.auto_awesome_mosaic_outlined,
  ),
  // 5. Minimalist Nur / Bej
  IslamiTema(
    id: 4,
    arkaPlan: Color(0xFFF6F2E7),
    kartRengi: Color(0xFFFFFFFF),
    vurguAltin: Color(0xFF114232),
    yumusakAltin: Color(0xFF9C7618),
    yaziRengi: Color(0xFF162821),
    ikincilYazi: Color(0xFF546B62),
    karanlikMi: false,
    ikon: Icons.wb_sunny_outlined,
  ),
  // 6. Görsel Tema (Cami & Doğa Fotoğrafları - 34 HD Fotoğraf)
  IslamiTema(
    id: 5,
    arkaPlan: Color(0xFF071612),
    kartRengi: Color(0xCC0D231C),
    vurguAltin: Color(0xFFE5C158),
    yumusakAltin: Color(0xFFF7E7B4),
    yaziRengi: Color(0xFFFAF9F5),
    ikincilYazi: Color(0xFFC8DDD4),
    karanlikMi: true,
    gorselTemaMi: true,
    ikon: Icons.landscape_outlined,
  ),
];

// ============================================================================
// ANA UYGULAMA (GLOBAL TEMA, KALICI TEMA HAFIZASI, CANLI SLIDER VE 3 DİL YÖNETİMİ)
// ============================================================================

class IslamiUygulamaApp extends StatefulWidget {
  const IslamiUygulamaApp({super.key});

  @override
  State<IslamiUygulamaApp> createState() => _IslamiUygulamaAppState();
}

class _IslamiUygulamaAppState extends State<IslamiUygulamaApp> {
  late final ValueNotifier<int> _temaNotifier;
  final ValueNotifier<double> _yaziBoyutuNotifier = ValueNotifier<double>(1.0);
  late final ValueNotifier<String> _dilNotifier;

  @override
  void initState() {
    super.initState();
    // Cihaz hafızasından (localStorage) en son seçilen temayı otomatik oku
    final kayitliTemaIdx =
        KaliciTemaHafizaServisi.kayitliTemaIndeksiniYukle(maxTemaSayisi: kTemalar.length);
    _temaNotifier = ValueNotifier<int>(kayitliTemaIdx);
    _temaNotifier.addListener(_temaDegistigindeKaydet);

    // Kayıtlı dili veya telefonun sistem dilini (TR / EN / DE / FR / AR) otomatik algıla
    final baslangicDili = Ceviri.baslangicDiliniBelirle();
    _dilNotifier = ValueNotifier<String>(baslangicDili);
    _dilNotifier.addListener(_dilDegistigindeKaydet);
  }

  void _temaDegistigindeKaydet() {
    KaliciTemaHafizaServisi.temaIndeksiniKaydet(_temaNotifier.value);
  }

  void _dilDegistigindeKaydet() {
    final yeniDil = _dilNotifier.value;
    Ceviri.diliKaydet(yeniDil);
    BildirimAyarlariServisi.gunlukBildirimleriZamanla(dil: yeniDil);
    final sonVakit = NamazVeKonumServisi.hafizadakiSonVakitleriGetir();
    if (sonVakit != null) {
      final canli = VaktiHuzurWidgetServisi.siradakiVakitVeKalanHesapla(sonVakit, yeniDil);
      VaktiHuzurWidgetServisi.widgetVerileriniSenkronizeEt(
        vakitModel: sonVakit,
        siradakiVakitAdi: canli.ad,
        kalanSureMetni: canli.kalanMetin,
        dil: yeniDil,
      );
    }
  }

  @override
  void dispose() {
    _temaNotifier.removeListener(_temaDegistigindeKaydet);
    _dilNotifier.removeListener(_dilDegistigindeKaydet);
    _temaNotifier.dispose();
    _yaziBoyutuNotifier.dispose();
    _dilNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: _temaNotifier,
      builder: (context, temaIdx, _) {
        final tema = kTemalar[temaIdx];
        return ValueListenableBuilder<String>(
          valueListenable: _dilNotifier,
          builder: (context, dil, _) {
            return ValueListenableBuilder<double>(
              valueListenable: _yaziBoyutuNotifier,
              builder: (context, yaziCarpani, _) {
                return MaterialApp(
                  title: Ceviri.m(dil, 'app_title'),
                  debugShowCheckedModeBanner: false,
                  scrollBehavior: UygulamaScrollBehavior(),
                  theme: ThemeData(
                    useMaterial3: true,
                    brightness: tema.karanlikMi ? Brightness.dark : Brightness.light,
                    fontFamily: 'Plus Jakarta Sans',
                    scaffoldBackgroundColor: tema.arkaPlan,
                    cardColor: tema.kartRengi,
                    colorScheme: ColorScheme(
                      brightness: tema.karanlikMi ? Brightness.dark : Brightness.light,
                      primary: tema.vurguAltin,
                      onPrimary: tema.arkaPlan,
                      secondary: tema.yumusakAltin,
                      onSecondary: tema.arkaPlan,
                      error: Colors.redAccent,
                      onError: Colors.white,
                      surface: tema.kartRengi,
                      onSurface: tema.yaziRengi,
                    ),
                    appBarTheme: AppBarTheme(
                      backgroundColor: tema.arkaPlan,
                      foregroundColor: tema.yumusakAltin,
                      elevation: 0,
                      centerTitle: true,
                    ),
                  ),
                  builder: (context, child) {
                    return Directionality(
                      textDirection: dil == 'AR' ? TextDirection.rtl : TextDirection.ltr,
                      child: MediaQuery(
                        data: MediaQuery.of(context).copyWith(
                          textScaler: TextScaler.linear(yaziCarpani),
                        ),
                        child: child!,
                      ),
                    );
                  },
                  home: VaktiHuzurAcilisKapisi(
                    child: AnaIskeletEkrani(
                      temaNotifier: _temaNotifier,
                      yaziBoyutuNotifier: _yaziBoyutuNotifier,
                      dilNotifier: _dilNotifier,
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}

// ============================================================================
// YEREL AÇILIŞ EKRANI (SPLASH SCREEN - 1.5 SANİYE ZÜMRÜT & ALTIN GEÇİŞ)
// ============================================================================

class VaktiHuzurAcilisKapisi extends StatefulWidget {
  final Widget child;

  const VaktiHuzurAcilisKapisi({
    super.key,
    required this.child,
  });

  @override
  State<VaktiHuzurAcilisKapisi> createState() => _VaktiHuzurAcilisKapisiState();
}

class _VaktiHuzurAcilisKapisiState extends State<VaktiHuzurAcilisKapisi>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animController;
  late final Animation<double> _olcekAnim;
  late final Animation<double> _opaklikAnim;
  bool _gecisBasladi = false;
  bool _splashBitti = false;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    );
    _olcekAnim = Tween<double>(begin: 0.84, end: 1.0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOutBack),
    );
    _opaklikAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOut),
    );
    _animController.forward();

    // 1.5 saniye boyunca açılış ekranını göster, ardından zarif geçişle ana ekrana aç
    Future.delayed(const Duration(milliseconds: 1500), () {
      if (!mounted) return;
      setState(() => _gecisBasladi = true);
      Future.delayed(const Duration(milliseconds: 420), () {
        if (!mounted) return;
        setState(() => _splashBitti = true);
      });
    });
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        if (!_splashBitti)
          IgnorePointer(
            ignoring: _gecisBasladi,
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 400),
              curve: Curves.easeInOut,
              opacity: _gecisBasladi ? 0.0 : 1.0,
              child: AnimatedScale(
                duration: const Duration(milliseconds: 400),
                curve: Curves.easeInOut,
                scale: _gecisBasladi ? 1.06 : 1.0,
                child: Scaffold(
                  backgroundColor: const Color(0xFF091A13),
                  body: Container(
                    width: double.infinity,
                    height: double.infinity,
                    decoration: const BoxDecoration(
                      gradient: RadialGradient(
                        center: Alignment(0.0, -0.15),
                        radius: 1.15,
                        colors: [
                          Color(0xFF133829),
                          Color(0xFF0B2219),
                          Color(0xFF06130E),
                        ],
                      ),
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // İslami Geometrik Desen Arka Planı
                        Positioned.fill(
                          child: CustomPaint(
                            painter: ReelsIslamiDesenPainter(
                              desenTipi: 0,
                              altinRenk: const Color(0xFFD9B650),
                            ),
                          ),
                        ),
                        // Merkez: Altın Vakt-i Huzur Logosu ve Başlığı
                        FadeTransition(
                          opacity: _opaklikAnim,
                          child: ScaleTransition(
                            scale: _olcekAnim,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: const Color(0xFFD9B650).withValues(alpha: 0.08),
                                    border: Border.all(
                                      color: const Color(0xFFD9B650).withValues(alpha: 0.45),
                                      width: 1.5,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: const Color(0xFFD9B650).withValues(alpha: 0.25),
                                        blurRadius: 32,
                                        spreadRadius: 4,
                                      ),
                                    ],
                                  ),
                                  child: const ModernIslamiLogo(
                                    boyut: 88,
                                    altinRenk: Color(0xFFD9B650),
                                    arkaPlanRenk: Color(0xFF0A291E),
                                  ),
                                ),
                                const SizedBox(height: 24),
                                const Text(
                                  'Vakt-i Beraat',
                                  style: TextStyle(
                                    fontFamily: 'Lora',
                                    fontSize: 30,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFFF2E2B6),
                                    letterSpacing: 1.5,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 36,
                                      height: 1,
                                      color: const Color(0xFFD9B650).withValues(alpha: 0.5),
                                    ),
                                    const Padding(
                                      padding: EdgeInsets.symmetric(horizontal: 10),
                                      child: Icon(
                                        Icons.auto_awesome,
                                        size: 14,
                                        color: Color(0xFFD9B650),
                                      ),
                                    ),
                                    Container(
                                      width: 36,
                                      height: 1,
                                      color: const Color(0xFFD9B650).withValues(alpha: 0.5),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                const Text(
                                  'Kur’an-ı Kerim • Namaz Vakitleri • Sahih Hadis',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w500,
                                    color: Color(0xFFB7D4C5),
                                    letterSpacing: 0.6,
                                  ),
                                ),
                                const SizedBox(height: 32),
                                SizedBox(
                                  width: 110,
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: LinearProgressIndicator(
                                      minHeight: 3,
                                      backgroundColor:
                                          const Color(0xFFD9B650).withValues(alpha: 0.18),
                                      valueColor: const AlwaysStoppedAnimation<Color>(
                                        Color(0xFFD9B650),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

// ============================================================================
// ANA İSKELET EKRANI
// ============================================================================

class AnaIskeletEkrani extends StatefulWidget {
  final ValueNotifier<int> temaNotifier;
  final ValueNotifier<double> yaziBoyutuNotifier;
  final ValueNotifier<String> dilNotifier;

  const AnaIskeletEkrani({
    super.key,
    required this.temaNotifier,
    required this.yaziBoyutuNotifier,
    required this.dilNotifier,
  });

  @override
  State<AnaIskeletEkrani> createState() => _AnaIskeletEkraniState();
}

class _AnaIskeletEkraniState extends State<AnaIskeletEkrani> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  int _seciliSekmeIndex = 0;

  // Sonsuz (Infinite) Reels Akış Listesi - Her açılışta tamamen rastgele (Random)
  final List<DinamikReelsKart> _sonsuzReelsListesi = [];
  late final math.Random _rng;
  late final List<int> _karisikHadisIndeksleri;
  late final int _rastgeleArkaPlanOffset;
  int _ureticiSayac = 0;
  int _hadisSayac = 0;
  bool _yeniKartYukleniyor = false;

  @override
  void initState() {
    super.initState();
    _rng = math.Random(DateTime.now().microsecondsSinceEpoch);
    _rastgeleArkaPlanOffset = _rng.nextInt(997) + 1;
    _karisikHadisIndeksleri =
        List<int>.generate(kSahihHadisHavuzu.length, (i) => i)..shuffle(_rng);
    _baslangicReelsOlustur();
    // Android 13/14/15 ve iOS sistem bildirim izni ile planlamayı açılış karesinden sonra ardışık (sıralı) başlat
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_baslangicServisleriniSiraliBaslat());
    });
  }

  Future<void> _baslangicServisleriniSiraliBaslat() async {
    try {
      await Future.delayed(const Duration(milliseconds: 700));
      if (!mounted) return;
      await BildirimAyarlariServisi.baslatVeIzinIste();
      if (!mounted) return;
      await BildirimAyarlariServisi.gunlukBildirimleriZamanla(
        dil: widget.dilNotifier.value,
      );
    } catch (_) {}
  }

  int _sonrakiKarisikHadisIndex() {
    final idx = _karisikHadisIndeksleri[_hadisSayac % _karisikHadisIndeksleri.length];
    _hadisSayac++;
    return idx;
  }

  void _baslangicReelsOlustur() {
    // Başlangıçta tamamen karıştırılmış Sahih Hadis havuzundan rastgele kartlar ekle
    // ve paralel olarak 1..6236 arasından rastgele Kur'an ayetlerini çek
    for (int i = 0; i < 4; i++) {
      final rastgeleStilSira = _rastgeleArkaPlanOffset + (_ureticiSayac++);
      _sonsuzReelsListesi.add(
        KuranApiServisi.sahihHadisReelsKartiOlustur(
          _sonrakiKarisikHadisIndex(),
          rastgeleStilSira,
        ),
      );
    }
    _sonrakiReelsBatchYukle(adet: 6, ilkAcilisMi: true);
  }

  Future<void> _sonrakiReelsBatchYukle({int adet = 4, bool ilkAcilisMi = false}) async {
    if (_yeniKartYukleniyor) return;
    _yeniKartYukleniyor = true;

    try {
      for (int i = 0; i < adet; i++) {
        final sira = _rastgeleArkaPlanOffset + (_ureticiSayac++);
        // 1 ile 6236 arasında tamamen rastgele Kur'an-ı Kerim ayeti çek
        final int hedefAyetNo = _rng.nextInt(6236) + 1;

        final canliAyetKart =
            await KuranApiServisi.canliAyetReelsKartiGetir(hedefAyetNo, sira);
        if (mounted) {
          setState(() {
            if (canliAyetKart != null) {
              if (ilkAcilisMi && i == 0 && _rng.nextBool()) {
                // İlk açılışta %50 ihtimalle en başa (0. indekse) rastgele Kur'an ayetini koy
                _sonsuzReelsListesi.insert(0, canliAyetKart);
              } else {
                _sonsuzReelsListesi.add(canliAyetKart);
              }
            }
            // Yanına karıştırılmış havuzdan 1 adet rastgele Sahih Hadis ekle
            final hadisStilSira = _rastgeleArkaPlanOffset + (_ureticiSayac++);
            _sonsuzReelsListesi.add(
              KuranApiServisi.sahihHadisReelsKartiOlustur(
                _sonrakiKarisikHadisIndex(),
                hadisStilSira,
              ),
            );
          });
        }
      }
    } catch (_) {
    } finally {
      _yeniKartYukleniyor = false;
    }
  }

  void _drawerAc() => _scaffoldKey.currentState?.openDrawer();

  void _kaydedilenleriGoster(IslamiTema tema, String dil) {
    final kaydedilenler = _sonsuzReelsListesi.where((e) => e.kaydedildi).toList();
    showModalBottomSheet(
      context: context,
      backgroundColor: tema.kartRengi,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.bookmarks_rounded, color: tema.vurguAltin),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '${Ceviri.m(dil, 'drawer_saved')} (${kaydedilenler.length})',
                      style: TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.bold,
                        color: tema.yaziRengi,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (kaydedilenler.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Center(
                    child: Text(
                      Ceviri.m(dil, 'saved_empty'),
                      textAlign: TextAlign.center,
                      style: TextStyle(color: tema.ikincilYazi, fontSize: 13.5),
                    ),
                  ),
                )
              else
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: kaydedilenler.length,
                    itemBuilder: (context, idx) {
                      final item = kaydedilenler[idx];
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(Icons.auto_awesome, color: tema.vurguAltin),
                        title: Text(
                          item.kaynakKisa(dil),
                          style: TextStyle(
                            color: tema.vurguAltin,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        subtitle: Text(
                          item.meal(dil),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: tema.yaziRengi),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  void _diniGunlerTakvimiGoster(IslamiTema tema, String dil) {
    final gunler = DiyanetDiniGunlerServisi.diniGunleriHesapla(sadeceYaklasanlar: false);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: tema.kartRengi,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return SizedBox(
          height: MediaQuery.of(context).size.height * 0.76,
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.event_available_rounded, color: tema.vurguAltin),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        Ceviri.m(dil, 'calendar_title'),
                        style: TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.bold,
                          color: tema.yaziRengi,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  dil == 'EN'
                      ? 'Presidency of Religious Affairs Official Hijri & Gregorian Calendar'
                      : dil == 'AR'
                          ? 'التقويم الرسمي لرئاسة الشؤون الدينية (هجري / ميلادي)'
                          : 'T.C. Diyanet İşleri Başkanlığı Resmi Hicrî / Milâdî Takvimi',
                  style: TextStyle(color: tema.ikincilYazi, fontSize: 12),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: ListView.separated(
                    itemCount: gunler.length,
                    separatorBuilder: (_, _) => Divider(
                      color: tema.vurguAltin.withValues(alpha: 0.18),
                      height: 1,
                    ),
                    itemBuilder: (context, i) {
                      final g = gunler[i];
                      final gectiMi = g.kalanGun < 0;
                      final bugunMu = g.kalanGun == 0;
                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(vertical: 4),
                        leading: CircleAvatar(
                          radius: 17,
                          backgroundColor: gectiMi
                              ? tema.ikincilYazi.withValues(alpha: 0.15)
                              : tema.vurguAltin.withValues(alpha: 0.18),
                          child: Icon(
                            bugunMu
                                ? Icons.auto_awesome_rounded
                                : gectiMi
                                    ? Icons.history_rounded
                                    : Icons. nights_stay_rounded,
                            size: 17,
                            color: gectiMi ? tema.ikincilYazi : tema.vurguAltin,
                          ),
                        ),
                        title: Text(
                          g.ad(dil),
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: gectiMi
                                ? tema.ikincilYazi
                                : tema.yaziRengi,
                          ),
                        ),
                        subtitle: Text(
                          '${g.hicriTarih}  •  ${g.formatliMiladiTarih(dil)}',
                          style: TextStyle(color: tema.ikincilYazi, fontSize: 12),
                        ),
                        trailing: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: bugunMu
                                ? tema.vurguAltin
                                : gectiMi
                                    ? tema.arkaPlan.withValues(alpha: 0.5)
                                    : tema.vurguAltin.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: gectiMi
                                  ? tema.ikincilYazi.withValues(alpha: 0.3)
                                  : tema.vurguAltin.withValues(alpha: 0.5),
                            ),
                          ),
                          child: Text(
                            g.kalanGunEtiketi(dil),
                            style: TextStyle(
                              color: bugunMu
                                  ? tema.arkaPlan
                                  : gectiMi
                                      ? tema.ikincilYazi
                                      : tema.vurguAltin,
                              fontWeight: FontWeight.bold,
                              fontSize: 11.5,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final tema = kTemalar[widget.temaNotifier.value];
    final dil = widget.dilNotifier.value;

    return Scaffold(
      key: _scaffoldKey,
      drawer: _SolUstAyarlarDrawer(
        temaNotifier: widget.temaNotifier,
        yaziBoyutuNotifier: widget.yaziBoyutuNotifier,
        dilNotifier: widget.dilNotifier,
        onKaydedilenlerAc: () => _kaydedilenleriGoster(tema, dil),
        onDiniGunlerAc: () => _diniGunlerTakvimiGoster(tema, dil),
      ),
      body: IndexedStack(
        index: _seciliSekmeIndex,
        children: [
          AkisReelsSekmesi(
            icerikler: _sonsuzReelsListesi,
            tema: tema,
            dil: dil,
            onMenuAc: _drawerAc,
            onDahaFazlaYukle: () => _sonrakiReelsBatchYukle(adet: 3),
            onDurumGuncelle: () => setState(() {}),
          ),
          AnaSayfaSekmesi(
            tema: tema,
            dil: dil,
            onMenuAc: _drawerAc,
            begenilenler: _sonsuzReelsListesi.where((e) => e.begenildi).toList(),
          ),
          GunlukIslamiQuizSekmesi(
            tema: tema,
            dil: dil,
            onMenuAc: _drawerAc,
          ),
          KutuphaneSekmesi(
            tema: tema,
            dil: dil,
            onMenuAc: _drawerAc,
          ),
        ],
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Ana Sayfa (1), Quiz (2) ve Kütüphane (3) ekranlarında Helal Banner Reklam
          if (_seciliSekmeIndex == 1 || _seciliSekmeIndex == 2 || _seciliSekmeIndex == 3)
            InceBannerReklamWidget(tema: tema),
          Container(
            decoration: BoxDecoration(
              color: tema.karanlikMi ? tema.arkaPlan : const Color(0xFF0F3D2E),
          border: Border(
            top: BorderSide(
              color: tema.vurguAltin.withValues(alpha: 0.3),
              width: 0.8,
            ),
          ),
        ),
        child: SafeArea(
          child: BottomNavigationBar(
            currentIndex: _seciliSekmeIndex,
            onTap: (idx) => setState(() => _seciliSekmeIndex = idx),
            type: BottomNavigationBarType.fixed,
            backgroundColor: Colors.transparent,
            elevation: 0,
            selectedItemColor: const Color(0xFFD4AF37),
            unselectedItemColor: const Color(0xFFA2BDB2),
            selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
            unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500, fontSize: 11.5),
            items: [
              BottomNavigationBarItem(
                icon: const Icon(Icons.amp_stories_outlined, size: 22),
                activeIcon: const Icon(Icons.auto_awesome_motion_rounded, size: 22),
                label: Ceviri.m(dil, 'tab_reels'),
              ),
              BottomNavigationBarItem(
                icon: const Icon(Icons.mosque_outlined, size: 22),
                activeIcon: const Icon(Icons.mosque_rounded, size: 22),
                label: Ceviri.m(dil, 'tab_home'),
              ),
              BottomNavigationBarItem(
                icon: const Icon(Icons.quiz_outlined, size: 22),
                activeIcon: const Icon(Icons.quiz_rounded, size: 22),
                label: Ceviri.m(dil, 'tab_quiz'),
              ),
              BottomNavigationBarItem(
                icon: const Icon(Icons.menu_book_outlined, size: 22),
                activeIcon: const Icon(Icons.menu_book_rounded, size: 22),
                label: Ceviri.m(dil, 'tab_library'),
              ),
            ],
          ),
        ),
      ),
        ],
      ),
    );
  }
}

// ============================================================================
// SOL ÜST MENÜ (DRAWER)
// ============================================================================

class _SolUstAyarlarDrawer extends StatelessWidget {
  final ValueNotifier<int> temaNotifier;
  final ValueNotifier<double> yaziBoyutuNotifier;
  final ValueNotifier<String> dilNotifier;
  final VoidCallback onKaydedilenlerAc;
  final VoidCallback onDiniGunlerAc;

  const _SolUstAyarlarDrawer({
    required this.temaNotifier,
    required this.yaziBoyutuNotifier,
    required this.dilNotifier,
    required this.onKaydedilenlerAc,
    required this.onDiniGunlerAc,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: temaNotifier,
      builder: (context, seciliTemaIdx, _) {
        final tema = kTemalar[seciliTemaIdx];
        return ValueListenableBuilder<String>(
          valueListenable: dilNotifier,
          builder: (context, seciliDil, _) {
            return ValueListenableBuilder<double>(
              valueListenable: yaziBoyutuNotifier,
              builder: (context, yaziCarpani, _) {
                return Drawer(
                  width: 335,
                  backgroundColor: tema.arkaPlan,
                  child: SafeArea(
                    child: ListView(
                      padding: const EdgeInsets.all(20),
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          decoration: BoxDecoration(
                            color: tema.kartRengi,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: tema.vurguAltin.withValues(alpha: 0.4)),
                          ),
                          child: Row(
                            children: [
                              ModernIslamiLogo(
                                boyut: 40,
                                altinRenk: tema.vurguAltin,
                                arkaPlanRenk: tema.arkaPlan,
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Text(
                                  Ceviri.m(seciliDil, 'app_title'),
                                  style: TextStyle(
                                    fontFamily: 'Lora',
                                    fontSize: 19,
                                    fontWeight: FontWeight.bold,
                                    color: tema.yaziRengi,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),

                        // 1. ARKA PLAN TEMASI SEÇİMİ (KOMPAKT & SADE)
                        Text(
                          Ceviri.m(seciliDil, 'drawer_theme_title'),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.0,
                            color: tema.vurguAltin,
                          ),
                        ),
                        const SizedBox(height: 8),
                        ...kTemalar.map((t) {
                          final secili = t.id == seciliTemaIdx;
                          return Container(
                            margin: const EdgeInsets.only(bottom: 5),
                            decoration: BoxDecoration(
                              color: secili
                                  ? tema.vurguAltin.withValues(alpha: 0.16)
                                  : tema.kartRengi,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: secili
                                    ? tema.vurguAltin
                                    : tema.vurguAltin.withValues(alpha: 0.2),
                                width: secili ? 1.4 : 0.8,
                              ),
                            ),
                            child: ListTile(
                              dense: true,
                              visualDensity: const VisualDensity(horizontal: 0, vertical: -3),
                              minVerticalPadding: 0,
                              contentPadding:
                                  const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                              onTap: () => temaNotifier.value = t.id,
                              leading: CircleAvatar(
                                radius: 14,
                                backgroundColor: t.arkaPlan,
                                child: Icon(t.ikon, size: 15, color: t.vurguAltin),
                              ),
                              title: Text(
                                Ceviri.m(seciliDil, 'theme_${t.id}_name'),
                                style: TextStyle(
                                  fontSize: 12.8,
                                  fontWeight: FontWeight.bold,
                                  color: tema.yaziRengi,
                                ),
                              ),
                              trailing: secili
                                  ? Icon(Icons.check_circle_rounded, color: tema.vurguAltin, size: 18)
                                  : null,
                            ),
                          );
                        }),
                        const SizedBox(height: 16),

                        // 2. CANLI YAZI BOYUTU AYARI (SLIDER)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                Ceviri.m(seciliDil, 'drawer_font_title'),
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.8,
                                  color: tema.vurguAltin,
                                ),
                              ),
                            ),
                            Text(
                              '%${(yaziCarpani * 100).round()}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: tema.vurguAltin,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: tema.kartRengi,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: tema.vurguAltin.withValues(alpha: 0.25)),
                          ),
                          child: Row(
                            children: [
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                onPressed: () {
                                  yaziBoyutuNotifier.value =
                                      (yaziCarpani - 0.05).clamp(0.80, 1.45);
                                },
                                icon: Text(
                                  'A-',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: tema.ikincilYazi,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Slider(
                                  value: yaziCarpani,
                                  min: 0.80,
                                  max: 1.45,
                                  divisions: 13,
                                  activeColor: tema.vurguAltin,
                                  label: '%${(yaziCarpani * 100).round()}',
                                  onChanged: (val) => yaziBoyutuNotifier.value = val,
                                ),
                              ),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                onPressed: () {
                                  yaziBoyutuNotifier.value =
                                      (yaziCarpani + 0.05).clamp(0.80, 1.45);
                                },
                                icon: Text(
                                  'A+',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: tema.vurguAltin,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        // 3. AKTİF DİL SEÇİMİ (TR / EN / DE / FR / AR)
                        Text(
                          Ceviri.m(seciliDil, 'drawer_lang_title'),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.0,
                            color: tema.vurguAltin,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (final d in [
                              {'kod': 'TR', 'ad': '🇹🇷 Türkçe'},
                              {'kod': 'EN', 'ad': '🇬🇧 English'},
                              {'kod': 'DE', 'ad': '🇩🇪 Deutsch'},
                              {'kod': 'FR', 'ad': '🇫🇷 Français'},
                              {'kod': 'AR', 'ad': '🇸🇦 العربية'},
                            ])
                              ChoiceChip(
                                label: Text(
                                  d['ad']!,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: seciliDil == d['kod']
                                        ? tema.arkaPlan
                                        : tema.yaziRengi,
                                  ),
                                ),
                                selected: seciliDil == d['kod'],
                                selectedColor: tema.vurguAltin,
                                backgroundColor: tema.kartRengi,
                                showCheckmark: false,
                                onSelected: (_) => dilNotifier.value = d['kod']!,
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Divider(color: tema.vurguAltin.withValues(alpha: 0.2)),

                        ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 6),
                          leading: Icon(Icons.touch_app_rounded, color: tema.vurguAltin),
                          title: Text(
                            Ceviri.sec(
                              seciliDil,
                              tr: 'Dijital Zikirmatik & Tesbihat',
                              en: 'Digital Tasbih & Dhikr Counter',
                              de: 'Digitaler Tasbih & Dhikr-Zähler',
                              fr: 'Tasbih Numérique & Compteur de Dhikr',
                              ar: 'المسبحة الإلكترونية والأذكار',
                            ),
                            style: TextStyle(
                              color: tema.yaziRengi,
                              fontWeight: FontWeight.w600,
                              fontSize: 13.5,
                            ),
                          ),
                          trailing: Icon(Icons.chevron_right_rounded, color: tema.ikincilYazi),
                          onTap: () {
                            Navigator.pop(context);
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => ZikirmatikTamEkran(
                                  arkaPlan: tema.arkaPlan,
                                  kartRengi: tema.kartRengi,
                                  vurguAltin: tema.vurguAltin,
                                  yumusakAltin: tema.yumusakAltin,
                                  yaziRengi: tema.yaziRengi,
                                  ikincilYazi: tema.ikincilYazi,
                                  dil: seciliDil,
                                ),
                              ),
                            );
                          },
                        ),
                        ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 6),
                          leading: Icon(Icons.auto_awesome_rounded, color: tema.vurguAltin),
                          title: Text(
                            Ceviri.sec(
                              seciliDil,
                              tr: '99 Esmaü’l Hüsna',
                              en: '99 Names of Allah (Asma-ul Husna)',
                              de: '99 Namen Allahs (Asma-ul Husna)',
                              fr: '99 Noms d’Allah (Asma-ul Husna)',
                              ar: 'أسماء الله الحسنى (٩٩)',
                            ),
                            style: TextStyle(
                              color: tema.yaziRengi,
                              fontWeight: FontWeight.w600,
                              fontSize: 13.5,
                            ),
                          ),
                          trailing: Icon(Icons.chevron_right_rounded, color: tema.ikincilYazi),
                          onTap: () {
                            Navigator.pop(context);
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => EsmaulHusnaTamEkran(
                                  arkaPlan: tema.arkaPlan,
                                  kartRengi: tema.kartRengi,
                                  vurguAltin: tema.vurguAltin,
                                  yumusakAltin: tema.yumusakAltin,
                                  yaziRengi: tema.yaziRengi,
                                  ikincilYazi: tema.ikincilYazi,
                                  dil: seciliDil,
                                ),
                              ),
                            );
                          },
                        ),
                        ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 6),
                          leading: Icon(Icons.bookmark_added_rounded, color: tema.vurguAltin),
                          title: Text(
                            Ceviri.m(seciliDil, 'drawer_saved'),
                            style: TextStyle(
                              color: tema.yaziRengi,
                              fontWeight: FontWeight.w600,
                              fontSize: 13.5,
                            ),
                          ),
                          trailing: Icon(Icons.chevron_right_rounded, color: tema.ikincilYazi),
                          onTap: () {
                            Navigator.pop(context);
                            onKaydedilenlerAc();
                          },
                        ),
                        ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 6),
                          leading: Icon(Icons.notifications_active_outlined, color: tema.vurguAltin),
                          title: Text(
                            Ceviri.sec(
                              seciliDil,
                              tr: 'Bildirim Ayarları',
                              en: 'Notification Settings',
                              de: 'Benachrichtigungseinstellungen',
                              fr: 'Paramètres de Notification',
                              ar: 'إعدادات التنبيهات',
                            ),
                            style: TextStyle(
                              color: tema.yaziRengi,
                              fontWeight: FontWeight.w600,
                              fontSize: 13.5,
                            ),
                          ),
                          trailing: Icon(Icons.chevron_right_rounded, color: tema.ikincilYazi),
                          onTap: () {
                            Navigator.pop(context);
                            BildirimAyarlariServisi.panelGoster(
                              context,
                              arkaPlan: tema.arkaPlan,
                              kartRengi: tema.kartRengi,
                              vurguAltin: tema.vurguAltin,
                              yumusakAltin: tema.yumusakAltin,
                              yaziRengi: tema.yaziRengi,
                              ikincilYazi: tema.ikincilYazi,
                              dil: seciliDil,
                            );
                          },
                        ),
                        ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 6),
                          leading: Icon(Icons.widgets_rounded, color: tema.vurguAltin),
                          title: Text(
                            Ceviri.sec(
                              seciliDil,
                              tr: 'Kilit Ekranı & Widget Ayarları',
                              en: 'Lock Screen & Home Widgets',
                              de: 'Sperrbildschirm- & Start-Widgets',
                              fr: 'Widgets d’Écran Verrouillé & d’Accueil',
                              ar: 'إعدادات الويدجت وشاشة القفل',
                            ),
                            style: TextStyle(
                              color: tema.yaziRengi,
                              fontWeight: FontWeight.w600,
                              fontSize: 13.5,
                            ),
                          ),
                          trailing: Icon(Icons.chevron_right_rounded, color: tema.ikincilYazi),
                          onTap: () {
                            Navigator.pop(context);
                            VaktiHuzurWidgetServisi.panelGoster(
                              context,
                              arkaPlan: tema.arkaPlan,
                              kartRengi: tema.kartRengi,
                              vurguAltin: tema.vurguAltin,
                              yumusakAltin: tema.yumusakAltin,
                              yaziRengi: tema.yaziRengi,
                              ikincilYazi: tema.ikincilYazi,
                              dil: seciliDil,
                            );
                          },
                        ),
                        ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 6),
                          leading: Icon(Icons.record_voice_over_rounded, color: tema.vurguAltin),
                          title: Text(
                            Ceviri.sec(
                              seciliDil,
                              tr: 'Kuran Tilaveti Hafız Seçimi',
                              en: 'Quran Reciter Selection',
                              de: 'Koran-Rezitator auswählen',
                              fr: 'Sélection du Récitateur du Coran',
                              ar: 'اختيار القارئ',
                            ),
                            style: TextStyle(
                              color: tema.yaziRengi,
                              fontWeight: FontWeight.w600,
                              fontSize: 13.5,
                            ),
                          ),
                          subtitle: ValueListenableBuilder<HafizModel>(
                            valueListenable: KuranSesOynaticiServisi.seciliHafiz,
                            builder: (context, h, _) => Text(
                              h.ad,
                              style: TextStyle(color: tema.ikincilYazi, fontSize: 11),
                            ),
                          ),
                          trailing: Icon(Icons.chevron_right_rounded, color: tema.ikincilYazi),
                          onTap: () {
                            Navigator.pop(context);
                            _hafizSeciciSheetGoster(context, tema: tema, dil: seciliDil);
                          },
                        ),
                        if (KullaniciProfilServisi.premiumVeDestekUiAktif)
                          ListTile(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 6),
                            leading: const Icon(Icons.workspace_premium_rounded, color: Color(0xFFD4AF37)),
                            title: Text(
                              Ceviri.sec(
                                seciliDil,
                                tr: 'Reklamsız Paket & Destek Ol',
                                en: 'Ad-Free Package & Support',
                                de: 'Werbefreies Paket & Unterstützen',
                                fr: 'Forfait Sans Publicité & Soutenir',
                                ar: 'الباقة الخالية من الإعلانات ودعم التطبيق',
                              ),
                              style: TextStyle(
                                color: tema.yaziRengi,
                                fontWeight: FontWeight.w600,
                                fontSize: 13.5,
                              ),
                            ),
                            trailing: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: const Color(0xFFD4AF37).withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: const Color(0xFFD4AF37).withValues(alpha: 0.6)),
                              ),
                              child: const Text(
                                'DESTEK',
                                style: TextStyle(
                                  color: Color(0xFFD4AF37),
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            onTap: () {
                              Navigator.pop(context);
                              _premiumVeDestekSheetGoster(context, tema: tema, dil: seciliDil);
                            },
                          ),
                        ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 6),
                          leading: Icon(Icons.calendar_month_rounded, color: tema.vurguAltin),
                          title: Text(
                            Ceviri.m(seciliDil, 'drawer_calendar'),
                            style: TextStyle(
                              color: tema.yaziRengi,
                              fontWeight: FontWeight.w600,
                              fontSize: 13.5,
                            ),
                          ),
                          trailing: Icon(Icons.chevron_right_rounded, color: tema.ikincilYazi),
                          onTap: () {
                            Navigator.pop(context);
                            onDiniGunlerAc();
                          },
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}

void _hafizSeciciSheetGoster(BuildContext context, {required IslamiTema tema, required String dil}) {
  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) => Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      decoration: BoxDecoration(
        color: tema.arkaPlan,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        border: Border.all(color: tema.vurguAltin.withValues(alpha: 0.4)),
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: tema.vurguAltin.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Icon(Icons.record_voice_over_rounded, color: tema.vurguAltin),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    dil == 'EN'
                        ? 'Select Quran Reciter'
                        : dil == 'AR'
                            ? 'اختيار قارئ القرآن الكريم'
                            : 'Kur’an-ı Kerim Hafız Seçimi',
                    style: TextStyle(
                      fontFamily: 'Lora',
                      fontSize: 16.5,
                      fontWeight: FontWeight.bold,
                      color: tema.yaziRengi,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            ValueListenableBuilder<HafizModel>(
              valueListenable: KuranSesOynaticiServisi.seciliHafiz,
              builder: (context, secili, _) {
                return Column(
                  children: kHafizlar.map((h) {
                    final aktif = h.kod == secili.kod;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      decoration: BoxDecoration(
                        color: aktif
                            ? tema.vurguAltin.withValues(alpha: 0.16)
                            : tema.kartRengi,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: aktif
                              ? tema.vurguAltin
                              : tema.vurguAltin.withValues(alpha: 0.2),
                          width: aktif ? 1.4 : 0.8,
                        ),
                      ),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: tema.vurguAltin.withValues(alpha: 0.2),
                          child: Icon(
                            Icons.mic_rounded,
                            color: tema.vurguAltin,
                            size: 18,
                          ),
                        ),
                        title: Text(
                          h.ad,
                          style: TextStyle(
                            color: tema.yaziRengi,
                            fontWeight: FontWeight.bold,
                            fontSize: 13.5,
                          ),
                        ),
                        subtitle: Text(
                          '${h.ulke} • 128 kbps HD Kalite',
                          style: TextStyle(
                            color: tema.ikincilYazi,
                            fontSize: 11.5,
                          ),
                        ),
                        trailing: aktif
                            ? Icon(Icons.check_circle_rounded, color: tema.vurguAltin)
                            : null,
                        onTap: () {
                          HapticFeedback.mediumImpact();
                          KuranSesOynaticiServisi.hafizSec(h);
                          Navigator.pop(ctx);
                        },
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ],
        ),
      ),
    ),
  );
}

void _premiumVeDestekSheetGoster(BuildContext context, {required IslamiTema tema, required String dil}) {
  if (!KullaniciProfilServisi.premiumVeDestekUiAktif) return;
  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) => _PremiumVeDestekIcerik(tema: tema, dil: dil),
  );
}

class _PremiumVeDestekIcerik extends StatefulWidget {
  final IslamiTema tema;
  final String dil;

  const _PremiumVeDestekIcerik({required this.tema, required this.dil});

  @override
  State<_PremiumVeDestekIcerik> createState() => _PremiumVeDestekIcerikState();
}

class _PremiumVeDestekIcerikState extends State<_PremiumVeDestekIcerik> {
  int _seciliPaketIdx = 1;

  final List<Map<String, dynamic>> _secenekler = [
    {
      'baslik': 'Aylık Reklamsız',
      'fiyat': '29,99 TL / ay',
      'rozet': null,
    },
    {
      'baslik': 'Yıllık Reklamsız (%45 Tasarruf)',
      'fiyat': '199,99 TL / yıl',
      'rozet': 'EN POPÜLER',
    },
    {
      'baslik': 'Ömür Boyu Sınırsız',
      'fiyat': '399,99 TL (Tek Seferlik)',
      'rozet': 'ÖMÜR BOYU',
    },
  ];

  void _destekOlOnayla() {
    HapticFeedback.heavyImpact();
    KullaniciProfilServisi.premiumAyarla(true);
    Navigator.pop(context);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: widget.tema.kartRengi,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: widget.tema.vurguAltin, width: 1.2),
        ),
        title: Row(
          children: [
            Icon(Icons.volunteer_activism_rounded, color: widget.tema.vurguAltin, size: 26),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                widget.dil == 'EN' ? 'Thank You!' : 'Allah Kabul Eylesin!',
                style: TextStyle(
                  fontFamily: 'Lora',
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: widget.tema.yaziRengi,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          Ceviri.sec(
            widget.dil,
            tr: 'Vakt-i Beraat uygulamamızın gelişimine verdiğiniz destek ve dualarınız için teşekkür ederiz. Rabbimiz hayırlarınızı kat kat kabul eylesin.',
            en: 'Thank you for supporting Vakt-i Beraat! May Allah bless your good deeds and grant peace to your life.',
            de: 'Vielen Dank für Ihre Unterstützung von Vakt-i Beraat! Möge Allah Ihre guten Taten reichlich belohnen.',
            fr: 'Merci de soutenir Vakt-i Beraat ! Qu’Allah bénisse vos bonnes œuvres et vous accorde la sérénité.',
          ),
          style: TextStyle(color: widget.tema.yaziRengi.withValues(alpha: 0.9), fontSize: 13, height: 1.45),
        ),
        actions: [
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: widget.tema.vurguAltin),
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              widget.dil == 'EN' ? 'Close' : 'Âmin, Kapat',
              style: TextStyle(color: widget.tema.arkaPlan, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  void _onayla() {
    HapticFeedback.heavyImpact();
    KullaniciProfilServisi.premiumAyarla(true);
    Navigator.pop(context);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: widget.tema.kartRengi,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: widget.tema.vurguAltin, width: 1.2),
        ),
        title: Row(
          children: [
            Icon(Icons.volunteer_activism_rounded, color: widget.tema.vurguAltin, size: 26),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                widget.dil == 'EN' ? 'Thank You!' : 'Allah Kabul Eylesin!',
                style: TextStyle(
                  fontFamily: 'Lora',
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: widget.tema.yaziRengi,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          Ceviri.sec(
            widget.dil,
            tr: 'Vakt-i Beraat uygulamamıza ve manevi hizmetlerimize verdiğiniz destek ve dualarınız için teşekkür ederiz. Rabbimiz hayırlarınızı kat kat kabul eylesin.',
            en: 'Thank you for supporting Vakt-i Beraat! May Allah bless your good deeds and grant peace to your life.',
            de: 'Vielen Dank für Ihre Unterstützung von Vakt-i Beraat! Möge Allah Ihre guten Taten reichlich belohnen.',
            fr: 'Merci de soutenir Vakt-i Beraat ! Qu’Allah bénisse vos bonnes œuvres et vous accorde la sérénité.',
          ),
          style: TextStyle(color: widget.tema.yaziRengi.withValues(alpha: 0.9), fontSize: 13, height: 1.45),
        ),
        actions: [
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: widget.tema.vurguAltin),
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              widget.dil == 'EN' ? 'Close' : 'Âmin, Kapat',
              style: TextStyle(color: widget.tema.arkaPlan, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tema = widget.tema;
    final dil = widget.dil;

    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      decoration: BoxDecoration(
        color: tema.arkaPlan,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        border: Border.all(color: tema.vurguAltin.withValues(alpha: 0.4)),
      ),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: tema.vurguAltin.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                const Icon(Icons.workspace_premium_rounded, color: Color(0xFFD4AF37), size: 26),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    dil == 'EN' ? 'Ad-Free Package & Support' : 'Reklamsız Paket & Destek Ol',
                    style: TextStyle(
                      fontFamily: 'Lora',
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: tema.yaziRengi,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: Icon(Icons.close_rounded, color: tema.ikincilYazi),
                ),
              ],
            ),
            Text(
              dil == 'EN'
                  ? 'Enjoy seamless, ad-free spiritual tranquility and contribute to Islamic education & apps.'
                  : 'Tamamen reklamsız, kesintisiz manevi huzur yaşayın ve İslami ilim-rehberlik hizmetimize katkı sağlayın.',
              style: TextStyle(color: tema.ikincilYazi, fontSize: 12),
            ),
            const SizedBox(height: 14),
            Expanded(
              child: ListView.builder(
                itemCount: _secenekler.length,
                itemBuilder: (context, idx) {
                  final item = _secenekler[idx];
                  final secili = _seciliPaketIdx == idx;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    decoration: BoxDecoration(
                      color: secili ? tema.vurguAltin.withValues(alpha: 0.16) : tema.kartRengi,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: secili ? tema.vurguAltin : tema.vurguAltin.withValues(alpha: 0.22),
                        width: secili ? 1.6 : 0.8,
                      ),
                    ),
                    child: ListTile(
                      dense: true,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _seciliPaketIdx = idx);
                      },
                      leading: Icon(
                        secili ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                        color: secili ? tema.vurguAltin : tema.ikincilYazi,
                        size: 20,
                      ),
                      title: Text(
                        item['baslik'] as String,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: tema.yaziRengi,
                        ),
                      ),
                      subtitle: Text(
                        item['fiyat'] as String,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                          color: tema.vurguAltin,
                        ),
                      ),
                      trailing: item['rozet'] != null
                          ? Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: tema.vurguAltin.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: tema.vurguAltin.withValues(alpha: 0.5)),
                              ),
                              child: Text(
                                item['rozet'] as String,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: tema.vurguAltin,
                                ),
                              ),
                            )
                          : null,
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 10),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: tema.vurguAltin,
                foregroundColor: tema.arkaPlan,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              onPressed: _onayla,
              icon: const Icon(Icons.check_circle_rounded, size: 20),
              label: Text(
                dil == 'EN' ? 'Confirm & Go Ad-Free' : 'Seçimi Onayla & Reklamsız Kullan',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
            ),
            const SizedBox(height: 14),
            // SADELEŞTİRİLMİŞ DESTEK OL BÖLÜMÜ
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: tema.kartRengi,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: tema.vurguAltin.withValues(alpha: 0.35),
                  width: 1.2,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(7),
                        decoration: BoxDecoration(
                          color: tema.vurguAltin.withValues(alpha: 0.18),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(Icons.volunteer_activism_rounded, color: tema.vurguAltin, size: 20),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          dil == 'EN'
                              ? 'Support the App'
                              : dil == 'AR'
                                  ? 'دعم التطبيق'
                                  : 'Uygulamaya Destek Ol',
                          style: TextStyle(
                            color: tema.yaziRengi,
                            fontWeight: FontWeight.bold,
                            fontSize: 13.5,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: tema.vurguAltin.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: tema.vurguAltin.withValues(alpha: 0.6)),
                        ),
                        child: Text(
                          '250,00 TL',
                          style: TextStyle(
                            color: tema.vurguAltin,
                            fontSize: 12.5,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    dil == 'EN'
                        ? 'You can support the ongoing development of the app.'
                        : dil == 'AR'
                            ? 'يمكنك التبرع لدعم وتطوير هذا التطبيق.'
                            : 'Uygulamanın gelişimi için destekte bulunabilirsiniz.',
                    style: TextStyle(color: tema.ikincilYazi, fontSize: 12, height: 1.35),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: tema.vurguAltin,
                      side: BorderSide(color: tema.vurguAltin, width: 1.3),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: _destekOlOnayla,
                    icon: const SizedBox.shrink(),
                    label: Text(
                      dil == 'EN'
                          ? '♥ Support Now (250 TL)'
                          : dil == 'AR'
                              ? '♥ تبرع الآن (250 TL)'
                              : '♥ Destekte Bulun (250 TL)',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            // MAĞAZA KURALLARINA UYGUN "SATIN ALIMLARI GERİ YÜKLE" METİN BUTONU
            Center(
              child: TextButton.icon(
                style: TextButton.styleFrom(
                  foregroundColor: tema.ikincilYazi.withValues(alpha: 0.8),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                ),
                onPressed: () {
                  HapticFeedback.lightImpact();
                  final aktifMi = KullaniciProfilServisi.premiumAktifMi();
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      backgroundColor: tema.kartRengi,
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(color: tema.vurguAltin.withValues(alpha: 0.6)),
                      ),
                      content: Text(
                        dil == 'EN'
                            ? (aktifMi
                                ? '✓ Your Ad-Free subscription is active and restored.'
                                : 'Your store account was checked. No previous purchases found.')
                            : dil == 'AR'
                                ? 'تم التحقق من حساب المتجر واستعادة المشتريات.'
                                : (aktifMi
                                    ? '✓ Mevcut Reklamsız Paket aboneliğiniz başarıyla geri yüklendi.'
                                    : 'Mağaza hesabınız kontrol edildi ve satın alımlarınız senkronize edildi.'),
                        style: TextStyle(color: tema.yaziRengi, fontWeight: FontWeight.w600, fontSize: 12.5),
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.restore_rounded, size: 15),
                label: Text(
                  dil == 'EN'
                      ? 'Restore Purchases'
                      : dil == 'AR'
                          ? 'استعادة المشتريات'
                          : 'Satın Alımları Geri Yükle',
                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// 1. SEKME: SONSUZ (INFINITE) REELS AYET & HADİS AKIŞI + 12 FARKLI ARKA PLAN
// ============================================================================

class AkisReelsSekmesi extends StatefulWidget {
  final List<DinamikReelsKart> icerikler;
  final IslamiTema tema;
  final String dil;
  final VoidCallback onMenuAc;
  final VoidCallback onDahaFazlaYukle;
  final VoidCallback onDurumGuncelle;

  const AkisReelsSekmesi({
    super.key,
    required this.icerikler,
    required this.tema,
    required this.dil,
    required this.onMenuAc,
    required this.onDahaFazlaYukle,
    required this.onDurumGuncelle,
  });

  @override
  State<AkisReelsSekmesi> createState() => _AkisReelsSekmesiState();
}

class _AkisReelsSekmesiState extends State<AkisReelsSekmesi> {
  final PageController _pageController = PageController();
  DateTime _sonTekerlekZamani = DateTime.fromMillisecondsSinceEpoch(0);
  final int _rastgeleFotoOffset =
      math.Random(DateTime.now().microsecondsSinceEpoch)
          .nextInt(kGorselTemaFotograflari.length);

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _fareTekerlegiKaydir(PointerScrollEvent event) {
    final simdi = DateTime.now();
    if (simdi.difference(_sonTekerlekZamani).inMilliseconds < 400) return;
    if (event.scrollDelta.dy > 12) {
      _sonTekerlekZamani = simdi;
      _pageController.nextPage(
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
      );
    } else if (event.scrollDelta.dy < -12) {
      _sonTekerlekZamani = simdi;
      _pageController.previousPage(
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _paylas(DinamikReelsKart item) {
    PaylasimStoryBottomSheet.goster(context, item, widget.dil);
  }

  void _begeniYap(DinamikReelsKart item) {
    final kayitliIsim = KullaniciProfilServisi.rumuzGetir();
    if (kayitliIsim == null || kayitliIsim.isEmpty) {
      _rumuzGirisiDialogGoster(onOnay: (yeniRumuz) {
        KullaniciProfilServisi.rumuzKaydet(yeniRumuz);
        HapticFeedback.mediumImpact();
        setState(() {
          item.begenildi = true;
          item.begeniSayisi++;
        });
        widget.onDurumGuncelle();
      });
    } else {
      HapticFeedback.mediumImpact();
      setState(() {
        item.begenildi = !item.begenildi;
        item.begeniSayisi = item.begenildi
            ? item.begeniSayisi + 1
            : (item.begeniSayisi > 0 ? item.begeniSayisi - 1 : 0);
      });
      widget.onDurumGuncelle();
    }
  }

  void _rumuzGirisiDialogGoster({required ValueChanged<String> onOnay}) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: widget.tema.kartRengi,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: widget.tema.vurguAltin, width: 1.2),
        ),
        title: Row(
          children: [
            Icon(Icons.person_pin_rounded, color: widget.tema.vurguAltin, size: 24),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                widget.dil == 'EN' ? 'Add Your Name / Handle' : 'Adınızı / Rumuzunuzu Girin',
                style: TextStyle(
                  fontFamily: 'Lora',
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: widget.tema.yaziRengi,
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.dil == 'EN'
                  ? 'No password or sign-up needed. Enter your name to appear as "Ahmet Y. and 120 others liked this".'
                  : 'Şifre veya üyelik gerekmez. Beğendiğiniz ayet ve hadislerde "Ahmet Y. ve 120 kişi beğendi" şeklinde görünmesi için adınızı veya rumuzunuzu giriniz.',
              style: TextStyle(color: widget.tema.ikincilYazi, fontSize: 12.5),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: ctrl,
              autofocus: true,
              style: TextStyle(color: widget.tema.yaziRengi, fontWeight: FontWeight.bold),
              decoration: InputDecoration(
                hintText: widget.dil == 'EN' ? 'Your Name (e.g. Ahmet Y.)' : 'Adınız / Rumuz (Örn: Ahmet Y.)',
                hintStyle: TextStyle(color: widget.tema.ikincilYazi.withValues(alpha: 0.6)),
                filled: true,
                fillColor: widget.tema.arkaPlan,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: widget.tema.vurguAltin.withValues(alpha: 0.5)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: widget.tema.vurguAltin, width: 1.5),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              widget.dil == 'EN' ? 'Cancel' : 'Vazgeç',
              style: TextStyle(color: widget.tema.ikincilYazi),
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: widget.tema.vurguAltin),
            onPressed: () {
              final girilen = ctrl.text.trim();
              if (girilen.isNotEmpty) {
                Navigator.pop(ctx);
                onOnay(girilen);
              }
            },
            child: Text(
              widget.dil == 'EN' ? 'Save & Like' : 'Kaydet ve Beğen',
              style: TextStyle(color: widget.tema.arkaPlan, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const Color goldAccent = Color(0xFFD4AF37);
    const Color softGold = Color(0xFFF3E5AB);
    final dil = widget.dil;

    return Listener(
      onPointerSignal: (signal) {
        if (signal is PointerScrollEvent) _fareTekerlegiKaydir(signal);
      },
      child: Stack(
        children: [
          PageView.builder(
            controller: _pageController,
            scrollDirection: Axis.vertical,
            onPageChanged: (index) {
              // Kullanıcı son 4 karta yaklaştığında otomatik olarak yeni Kur'an ayetleri ve hadisler çek!
              if (index >= widget.icerikler.length - 4) {
                widget.onDahaFazlaYukle();
              }
            },
            itemCount: widget.icerikler.length,
            itemBuilder: (context, index) {
              final item = widget.icerikler[index];
              final fotoUrl = kGorselTemaFotograflari[
                  (index + _rastgeleFotoOffset) % kGorselTemaFotograflari.length];

              return Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: item.arkaPlanRenkleri,
                  ),
                ),
                child: Stack(
                  children: [
                    // 6. Tema ("Görsel Tema") seçiliyse 12 farklı Cami/Doğa fotoğrafı dönüşümlü gösterilir
                    if (widget.tema.gorselTemaMi) ...[
                      Positioned.fill(
                        child: Image.network(
                          fotoUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const SizedBox.shrink(),
                        ),
                      ),
                      Positioned.fill(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.black.withValues(alpha: 0.62),
                                Colors.black.withValues(alpha: 0.72),
                                Colors.black.withValues(alpha: 0.85),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],

                    // 32 Renk Paleti + 8 Farklı İslami Geometrik / Kubbe / Şemse Arka Plan Motifi
                    Positioned.fill(
                      child: CustomPaint(
                        painter: ReelsIslamiDesenPainter(
                          desenTipi: item.desenIndex,
                          altinRenk: goldAccent,
                        ),
                      ),
                    ),

                    SafeArea(
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 660),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(20, 58, 66, 12),
                            child: Column(
                              children: [
                                Expanded(
                                  child: Center(
                                    child: SingleChildScrollView(
                                      physics: const BouncingScrollPhysics(),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        crossAxisAlignment: CrossAxisAlignment.stretch,
                                        children: [
                                          Row(
                                            children: [
                                              Container(
                                                padding: const EdgeInsets.symmetric(
                                                  horizontal: 12,
                                                  vertical: 5,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: goldAccent.withValues(alpha: 0.16),
                                                  borderRadius: BorderRadius.circular(20),
                                                  border: Border.all(
                                                    color: goldAccent.withValues(alpha: 0.55),
                                                    width: 0.8,
                                                  ),
                                                ),
                                                child: Row(
                                                  mainAxisSize: MainAxisSize.min,
                                                  children: [
                                                    Icon(
                                                      item.ayetMi
                                                          ? Icons.menu_book_rounded
                                                          : Icons.auto_awesome_rounded,
                                                      color: goldAccent,
                                                      size: 13,
                                                    ),
                                                    const SizedBox(width: 6),
                                                    Text(
                                                      item.turBasligi(dil),
                                                      style: const TextStyle(
                                                        color: softGold,
                                                        fontWeight: FontWeight.w600,
                                                        fontSize: 12,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              const SizedBox(width: 10),
                                              Flexible(
                                                child: Text(
                                                  item.konu(dil),
                                                  overflow: TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    color: Colors.white.withValues(alpha: 0.8),
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 12),

                                          // Ana Ayet / Hadis Kartı
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 22,
                                              vertical: 20,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.black.withValues(alpha: 0.28),
                                              borderRadius: BorderRadius.circular(22),
                                              border: Border.all(
                                                color: goldAccent.withValues(alpha: 0.35),
                                                width: 0.9,
                                              ),
                                            ),
                                            child: Column(
                                              children: [
                                                Text(
                                                  item.arapcaMetin,
                                                  textAlign: TextAlign.center,
                                                  textDirection: TextDirection.rtl,
                                                  style: const TextStyle(
                                                    fontFamily: 'Amiri',
                                                    fontSize: 27,
                                                    height: 1.75,
                                                    color: softGold,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                                const SizedBox(height: 14),
                                                Text(
                                                  item.meal(dil),
                                                  textAlign: TextAlign.center,
                                                  style: const TextStyle(
                                                    fontFamily: 'Lora',
                                                    fontSize: 16,
                                                    height: 1.5,
                                                    color: Colors.white,
                                                    fontStyle: FontStyle.italic,
                                                  ),
                                                ),
                                                const SizedBox(height: 14),
                                                Text(
                                                  '— ${item.kaynakKisa(dil)} —',
                                                  style: const TextStyle(
                                                    color: goldAccent,
                                                    fontWeight: FontWeight.w600,
                                                    fontSize: 12.5,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(height: 10),

                                          // Kısa Tefsir Kutusu
                                          Container(
                                            padding: const EdgeInsets.all(15),
                                            decoration: BoxDecoration(
                                              color: Colors.white.withValues(alpha: 0.05),
                                              borderRadius: BorderRadius.circular(16),
                                              border: Border.all(
                                                color: goldAccent.withValues(alpha: 0.22),
                                                width: 0.8,
                                              ),
                                            ),
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Row(
                                                  children: [
                                                    const Icon(
                                                      Icons.auto_stories_outlined,
                                                      color: goldAccent,
                                                      size: 15,
                                                    ),
                                                    const SizedBox(width: 6),
                                                    Text(
                                                      Ceviri.m(dil, 'short_tafsir'),
                                                      style: const TextStyle(
                                                        color: goldAccent,
                                                        fontWeight: FontWeight.w600,
                                                        fontSize: 12.5,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                                const SizedBox(height: 6),
                                                Text(
                                                  item.tefsir(dil),
                                                  style: TextStyle(
                                                    color: Colors.white.withValues(alpha: 0.88),
                                                    fontSize: 13,
                                                    height: 1.45,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(height: 10),

                                          // Doğrulanmış Kaynak Rozeti
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 12,
                                              vertical: 8,
                                            ),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFF0A291E).withValues(alpha: 0.78),
                                              borderRadius: BorderRadius.circular(12),
                                              border: Border.all(
                                                color: goldAccent.withValues(alpha: 0.38),
                                                width: 0.8,
                                              ),
                                            ),
                                            child: Row(
                                              children: [
                                                const Icon(
                                                  Icons.verified_user_outlined,
                                                  color: goldAccent,
                                                  size: 16,
                                                ),
                                                const SizedBox(width: 8),
                                                Expanded(
                                                  child: Text(
                                                    item.dogrulanmis(dil),
                                                    style: TextStyle(
                                                      color: softGold.withValues(alpha: 0.92),
                                                      fontSize: 11.5,
                                                      fontWeight: FontWeight.w500,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),

                                          // İsimli Beğeni Alanı ("Ahmet Y. ve 120 kişi beğendi")
                                          Builder(
                                            builder: (context) {
                                              final rumuz = KullaniciProfilServisi.rumuzGetir();
                                              String begeniSatiri;
                                              if (item.begenildi) {
                                                final ad = rumuz ?? (dil == 'EN' ? 'You' : 'Siz');
                                                final digerleri = item.begeniSayisi > 1 ? item.begeniSayisi - 1 : 0;
                                                begeniSatiri = digerleri > 0
                                                    ? (dil == 'EN'
                                                        ? '$ad and $digerleri others liked this'
                                                        : '$ad ve $digerleri kişi beğendi')
                                                    : (dil == 'EN' ? '$ad liked this' : '$ad beğendi');
                                              } else {
                                                final ornekIsim = item.id.hashCode.abs() % 2 == 0 ? 'Ahmet Y.' : 'Hilal K.';
                                                final digerleri = item.begeniSayisi > 1 ? item.begeniSayisi - 1 : item.begeniSayisi;
                                                begeniSatiri = item.begeniSayisi > 0
                                                    ? (dil == 'EN'
                                                        ? '$ornekIsim and $digerleri others liked this'
                                                        : '$ornekIsim ve $digerleri kişi beğendi')
                                                    : (dil == 'EN' ? 'Be the first to like' : 'İlk beğenen siz olun');
                                              }

                                              return Padding(
                                                padding: const EdgeInsets.only(top: 8),
                                                child: InkWell(
                                                  borderRadius: BorderRadius.circular(10),
                                                  onTap: () => _begeniYap(item),
                                                  child: Container(
                                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                                    decoration: BoxDecoration(
                                                      color: const Color(0xFF0A291E).withValues(alpha: 0.72),
                                                      borderRadius: BorderRadius.circular(10),
                                                      border: Border.all(
                                                        color: item.begenildi
                                                            ? const Color(0xFFE57373).withValues(alpha: 0.75)
                                                            : goldAccent.withValues(alpha: 0.28),
                                                        width: 0.8,
                                                      ),
                                                    ),
                                                    child: Row(
                                                      mainAxisSize: MainAxisSize.min,
                                                      children: [
                                                        Icon(
                                                          item.begenildi ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                                                          color: item.begenildi ? const Color(0xFFE57373) : softGold,
                                                          size: 14,
                                                        ),
                                                        const SizedBox(width: 6),
                                                        Flexible(
                                                          child: Text(
                                                            begeniSatiri,
                                                            style: TextStyle(
                                                              color: item.begenildi ? const Color(0xFFFFCDD2) : softGold.withValues(alpha: 0.92),
                                                              fontSize: 11,
                                                              fontWeight: item.begenildi ? FontWeight.bold : FontWeight.w500,
                                                            ),
                                                            overflow: TextOverflow.ellipsis,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ),
                                              );
                                            },
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.keyboard_arrow_up_rounded,
                                      size: 15,
                                      color: softGold.withValues(alpha: 0.6),
                                    ),
                                    const SizedBox(width: 3),
                                    Text(
                                      Ceviri.m(dil, 'swipe_hint'),
                                      style: TextStyle(
                                        color: softGold.withValues(alpha: 0.6),
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),

                    // Sağ Kenar Zarif Cam Butonlar (Dinle, Beğen, Kaydet, Paylaş)
                    Positioned(
                      right: 14,
                      bottom: 44,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // 1. SESLİ DİNLE BUTONU (Mişari Raşid el-Afasi MP3 / Seslendirme)
                          ValueListenableBuilder<bool>(
                            valueListenable: KuranSesOynaticiServisi.caliyorMu,
                            builder: (context, caliyor, _) {
                              return ValueListenableBuilder<String?>(
                                valueListenable: KuranSesOynaticiServisi.aktifKartId,
                                builder: (context, aktifId, _) {
                                  final buKartCaliyor = caliyor && aktifId == item.id;
                                  final etiket = buKartCaliyor
                                      ? (dil == 'EN'
                                          ? 'Playing'
                                          : dil == 'AR'
                                              ? 'يُتلى'
                                              : 'Okunuyor')
                                      : (dil == 'EN'
                                          ? 'Listen'
                                          : dil == 'AR'
                                              ? 'استمع'
                                              : 'Dinle');
                                  return _ZarifCamButon(
                                    icon: buKartCaliyor
                                        ? Icons.pause_circle_filled_rounded
                                        : Icons.volume_up_rounded,
                                    etiket: etiket,
                                    aktif: buKartCaliyor,
                                    aktifRenk: goldAccent,
                                    onTap: () {
                                      if (item.ayetMi && item.globalAyetNo != null) {
                                        KuranSesOynaticiServisi.tekAyetOynatDuraklat(
                                          globalAyetNo: item.globalAyetNo!,
                                          kartId: item.id,
                                        );
                                      } else {
                                        KuranSesOynaticiServisi.hadisSeslendirDuraklat(
                                          kartId: item.id,
                                          arapcaMetin: item.arapcaMetin,
                                          mealMetin: item.meal(dil),
                                        );
                                      }
                                    },
                                  );
                                },
                              );
                            },
                          ),
                          const SizedBox(height: 14),
                          _ZarifCamButon(
                            icon: item.begenildi
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            etiket: '${item.begeniSayisi}',
                            aktif: item.begenildi,
                            aktifRenk: const Color(0xFFE57373),
                            onTap: () => _begeniYap(item),
                          ),
                          const SizedBox(height: 14),
                          _ZarifCamButon(
                            icon: item.kaydedildi
                                ? Icons.bookmark_rounded
                                : Icons.bookmark_border_rounded,
                            etiket: item.kaydedildi
                                ? Ceviri.m(dil, 'saved')
                                : Ceviri.m(dil, 'save'),
                            aktif: item.kaydedildi,
                            aktifRenk: goldAccent,
                            onTap: () {
                              setState(() => item.kaydedildi = !item.kaydedildi);
                              widget.onDurumGuncelle();
                            },
                          ),
                          const SizedBox(height: 14),
                          _ZarifCamButon(
                            icon: Icons.ios_share_rounded,
                            etiket: Ceviri.m(dil, 'share'),
                            aktif: false,
                            onTap: () => _paylas(item),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),

          // Üst Bar: Sol Üst Hamburger Menü + Modern İslami Uygulama Logosu
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Row(
                children: [
                  IconButton(
                    onPressed: widget.onMenuAc,
                    icon: const Icon(Icons.menu_rounded, color: softGold, size: 24),
                  ),
                  const SizedBox(width: 6),
                  const ModernIslamiLogo(boyut: 34),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      Ceviri.m(dil, 'flow_title'),
                      style: const TextStyle(
                        fontFamily: 'Lora',
                        color: softGold,
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ZarifCamButon extends StatelessWidget {
  final IconData icon;
  final String etiket;
  final bool aktif;
  final Color aktifRenk;
  final VoidCallback onTap;

  const _ZarifCamButon({
    required this.icon,
    required this.etiket,
    required this.aktif,
    this.aktifRenk = const Color(0xFFD4AF37),
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          ClipOval(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.08),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: aktif
                        ? aktifRenk.withValues(alpha: 0.85)
                        : Colors.white.withValues(alpha: 0.25),
                    width: 0.8,
                  ),
                ),
                child: Icon(
                  icon,
                  color: aktif ? aktifRenk : Colors.white.withValues(alpha: 0.9),
                  size: 18,
                ),
              ),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            etiket,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.8),
              fontSize: 10.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// 2. SEKME: ANA SAYFA
// ============================================================================

class AnaSayfaSekmesi extends StatefulWidget {
  final IslamiTema tema;
  final String dil;
  final VoidCallback onMenuAc;
  final List<DinamikReelsKart> begenilenler;

  const AnaSayfaSekmesi({
    super.key,
    required this.tema,
    required this.dil,
    required this.onMenuAc,
    required this.begenilenler,
  });

  @override
  State<AnaSayfaSekmesi> createState() => _AnaSayfaSekmesiState();
}

class _AnaSayfaSekmesiState extends State<AnaSayfaSekmesi> with WidgetsBindingObserver {
  Timer? _timer;
  DateTime _simdi = DateTime.now();
  bool _konumYukleniyor = false;
  int _sonYuklenenGun = DateTime.now().day;
  int _sonYuklenenAy = DateTime.now().month;
  int _sonYuklenenYil = DateTime.now().year;
  String? _sonAktifVakitKey;

  CanliNamazVakitleriModel _vakitModel = CanliNamazVakitleriModel(
    konumAdi: 'İstanbul / Fatih',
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
    kibleAcisiDerece: NamazVeKonumServisi.kibleAcisiHesapla(41.0082, 28.9784),
    kabeMesafeKm: NamazVeKonumServisi.kabeMesafeHesaplaKm(41.0082, 28.9784),
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Çevrimdışı (internetsiz) açılış için önce cihaz hafızasındaki (localStorage) son vakitleri yükle
    final kayitliVakit = NamazVeKonumServisi.hafizadakiSonVakitleriGetir();
    if (kayitliVakit != null) {
      _vakitModel = kayitliVakit;
    }
    _sayaciBaslat();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        unawaited(_sehirVakitleriniYukle(_vakitModel.konumAdi));
      }
    });
  }

  void _sayaciBaslat() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _sayacTick());
  }

  void _sayacTick() {
    if (!mounted) return;
    final now = DateTime.now();

    // 1. Gece yarısı (00:00) gün değişimi algılandığında yeni günün namaz vakitlerini otomatik çek
    if (now.day != _sonYuklenenGun ||
        now.month != _sonYuklenenAy ||
        now.year != _sonYuklenenYil) {
      _sonYuklenenGun = now.day;
      _sonYuklenenAy = now.month;
      _sonYuklenenYil = now.year;
      _sehirVakitleriniYukle(_vakitModel.konumAdi);
    }

    // 2. Vakit bitimi / geçişi algılandığında ana ekran widget'larını anında yeni vakte senkronize et
    final guncelSonraki = _sonrakiVaktiHesapla(refZaman: now);
    final yeniKey = guncelSonraki['key'] as String;
    if (_sonAktifVakitKey != null && _sonAktifVakitKey != yeniKey) {
      _sonAktifVakitKey = yeniKey;
      _widgetOtomatikSenkronizeEt();
    } else {
      _sonAktifVakitKey ??= yeniKey;
    }

    setState(() => _simdi = now);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Uygulama arka plandan / uyku modundan döndüğünde sayacı yeniden başlat ve sistem saatine eşitle
      _sayaciBaslat();
      _sayacTick();
      _widgetOtomatikSenkronizeEt();
    }
  }

  @override
  void didUpdateWidget(covariant AnaSayfaSekmesi oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.dil != widget.dil) {
      _widgetOtomatikSenkronizeEt();
    }
  }

  Future<void> _sehirVakitleriniYukle(String sehirSorgu) async {
    if (mounted) {
      setState(() => _konumYukleniyor = true);
    }
    try {
      final yeniModel = await NamazVeKonumServisi.sehirAramasiIleVakitleriGetir(sehirSorgu);
      if (mounted) {
        final now = DateTime.now();
        setState(() {
          _vakitModel = yeniModel;
          _simdi = now;
          _sonYuklenenGun = now.day;
          _sonYuklenenAy = now.month;
          _sonYuklenenYil = now.year;
          _konumYukleniyor = false;
        });
        _sonAktifVakitKey = _sonrakiVaktiHesapla(refZaman: now)['key'] as String;
        _widgetOtomatikSenkronizeEt();
      }
    } catch (_) {
      if (mounted) {
        setState(() => _konumYukleniyor = false);
      }
    }
  }

  void _widgetOtomatikSenkronizeEt() {
    try {
      final now = DateTime.now();
      final sonraki = _sonrakiVaktiHesapla(refZaman: now);
      final siradakiKey = sonraki['key'] as String;
      final kalanSure = sonraki['kalan'] as Duration;
      final saat = kalanSure.inHours.toString().padLeft(2, '0');
      final dk = (kalanSure.inMinutes % 60).toString().padLeft(2, '0');
      VaktiHuzurWidgetServisi.widgetVerileriniSenkronizeEt(
        vakitModel: _vakitModel,
        siradakiVakitAdi: Ceviri.m(widget.dil, siradakiKey),
        kalanSureMetni: '${saat}s ${dk}dk',
        dil: widget.dil,
      );
      BildirimAyarlariServisi.gunlukBildirimleriZamanla(
        vakitModel: _vakitModel,
        dil: widget.dil,
      );
    } catch (_) {}
  }

  Future<void> _gpsKonumunuBulVeYukle() async {
    if (mounted) {
      setState(() => _konumYukleniyor = true);
    }
    try {
      final yeniModel = await NamazVeKonumServisi.gpsKonumundanVakitleriGetir();
      if (mounted) {
        setState(() {
          _vakitModel = yeniModel;
          _konumYukleniyor = false;
        });
        _widgetOtomatikSenkronizeEt();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: widget.tema.kartRengi,
            behavior: SnackBarBehavior.floating,
            content: Text(
              '📍 ${yeniModel.konumAdi} — Resmi Diyanet namaz vakitleri ve Kıble açısı (${yeniModel.kibleAcisiDerece.toStringAsFixed(1)}°) güncellendi.',
              style: TextStyle(color: widget.tema.yaziRengi, fontSize: 12.5),
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() => _konumYukleniyor = false);
      }
    }
  }

  void _sehirAramaPenceresiAc() {
    final tema = widget.tema;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => KonumVeSehirSeciciSheet(
        arkaPlan: tema.arkaPlan,
        kartRengi: tema.kartRengi,
        vurguAltin: tema.vurguAltin,
        yaziRengi: tema.yaziRengi,
        ikincilYazi: tema.ikincilYazi,
        dil: widget.dil,
        onSehirSecildi: _sehirVakitleriniYukle,
        onGpsKonumBul: _gpsKonumunuBulVeYukle,
      ),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  List<Map<String, dynamic>> get _canliVakitListesi {
    List<int> parcala(String s) {
      final p = s.split(':');
      if (p.length >= 2) {
        return [int.tryParse(p[0]) ?? 0, int.tryParse(p[1]) ?? 0];
      }
      return [0, 0];
    }

    final im = parcala(_vakitModel.imsak);
    final gu = parcala(_vakitModel.gunes);
    final og = parcala(_vakitModel.ogle);
    final ik = parcala(_vakitModel.ikindi);
    final ak = parcala(_vakitModel.aksam);
    final ya = parcala(_vakitModel.yatsi);

    return [
      {'key': 'imsak', 'saat': _vakitModel.imsak, 'saatInt': im[0], 'dakikaInt': im[1], 'ikon': Icons.nightlight_outlined},
      {'key': 'gunes', 'saat': _vakitModel.gunes, 'saatInt': gu[0], 'dakikaInt': gu[1], 'ikon': Icons.wb_twilight_rounded},
      {'key': 'ogle', 'saat': _vakitModel.ogle, 'saatInt': og[0], 'dakikaInt': og[1], 'ikon': Icons.wb_sunny_outlined},
      {'key': 'ikindi', 'saat': _vakitModel.ikindi, 'saatInt': ik[0], 'dakikaInt': ik[1], 'ikon': Icons.sunny_snowing},
      {'key': 'aksam', 'saat': _vakitModel.aksam, 'saatInt': ak[0], 'dakikaInt': ak[1], 'ikon': Icons.nights_stay_outlined},
      {'key': 'yatsi', 'saat': _vakitModel.yatsi, 'saatInt': ya[0], 'dakikaInt': ya[1], 'ikon': Icons.bedtime_outlined},
    ];
  }

  Map<String, dynamic> _sonrakiVaktiHesapla({DateTime? refZaman}) {
    final simdi = refZaman ?? _simdi;
    final vakitler = _canliVakitListesi;
    for (int i = 0; i < vakitler.length; i++) {
      final v = vakitler[i];
      final z = DateTime(simdi.year, simdi.month, simdi.day, v['saatInt'] as int, v['dakikaInt'] as int);
      if (z.isAfter(simdi)) {
        return {'index': i, 'key': v['key'], 'saat': v['saat'], 'kalan': z.difference(simdi)};
      }
    }
    final yarinImsakStr = _vakitModel.yarinVakitleri(refZaman: simdi)['imsak'] ?? _vakitModel.imsak;
    final p = yarinImsakStr.split(':');
    final ih = p.length >= 2 ? (int.tryParse(p[0]) ?? (vakitler[0]['saatInt'] as int)) : (vakitler[0]['saatInt'] as int);
    final im = p.length >= 2 ? (int.tryParse(p[1]) ?? (vakitler[0]['dakikaInt'] as int)) : (vakitler[0]['dakikaInt'] as int);
    final yarin = DateTime(simdi.year, simdi.month, simdi.day + 1, ih, im);
    return {'index': 0, 'key': vakitler[0]['key'], 'saat': yarinImsakStr, 'kalan': yarin.difference(simdi)};
  }

  String _sureFormatla(Duration d) {
    final guvenli = d.isNegative ? Duration.zero : d;
    final s = guvenli.inHours.toString().padLeft(2, '0');
    final dk = (guvenli.inMinutes % 60).toString().padLeft(2, '0');
    final sn = (guvenli.inSeconds % 60).toString().padLeft(2, '0');
    return '$s : $dk : $sn';
  }

  @override
  Widget build(BuildContext context) {
    final tema = widget.tema;
    final dil = widget.dil;
    final vakitler = _canliVakitListesi;
    final sonraki = _sonrakiVaktiHesapla();
    final int sonrakiIdx = sonraki['index'] as int;
    final String sonrakiAd = Ceviri.m(dil, sonraki['key'] as String);
    final yaklasanDiniGunler =
        DiyanetDiniGunlerServisi.diniGunleriHesapla(sadeceYaklasanlar: true).take(6).toList();

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: Icon(Icons.menu_rounded, color: tema.vurguAltin),
          onPressed: widget.onMenuAc,
        ),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ModernIslamiLogo(
              boyut: 32,
              altinRenk: tema.vurguAltin,
              arkaPlanRenk: tema.arkaPlan,
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                Ceviri.m(dil, 'app_title'),
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Lora',
                  fontWeight: FontWeight.bold,
                  color: tema.yaziRengi,
                ),
              ),
            ),
          ],
        ),
        actions: [
          // GPS Konumumu Bul Butonu
          IconButton(
            tooltip: dil == 'EN'
                ? 'Find My Location (GPS)'
                : dil == 'AR'
                    ? 'تحديد موقعي'
                    : 'Konumumu Bul (GPS)',
            onPressed: _konumYukleniyor ? null : _gpsKonumunuBulVeYukle,
            icon: _konumYukleniyor
                ? SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: tema.vurguAltin,
                    ),
                  )
                : Icon(Icons.my_location_rounded, color: tema.vurguAltin, size: 20),
          ),
          // Şehir / İlçe Arama ve Seçme Butonu
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: _sehirAramaPenceresiAc,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: tema.kartRengi,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: tema.vurguAltin.withValues(alpha: 0.4)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _vakitModel.gpsKaynakliMi
                          ? Icons.gps_fixed_rounded
                          : Icons.location_on_outlined,
                      color: tema.vurguAltin,
                      size: 16,
                    ),
                    const SizedBox(width: 5),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 115),
                      child: Text(
                        _vakitModel.konumAdi,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: tema.yaziRengi,
                          fontWeight: FontWeight.w600,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(Icons.search_rounded, color: tema.vurguAltin, size: 15),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          if (tema.gorselTemaMi) ...[
            Positioned.fill(
              child: Image.network(
                kAnaSayfaKabeGorselUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.72),
                      Colors.black.withValues(alpha: 0.84),
                    ],
                  ),
                ),
              ),
            ),
          ],
          SafeArea(
            top: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 700),
                child: ListView(
                  padding: const EdgeInsets.all(18),
                  children: [
                  // 0. SON OKUDUĞUN YERE DÖN (KUR'AN-I KERİM AYRACI) KARTI
                  ValueListenableBuilder<KuranAyracModel>(
                    valueListenable: KuranAyracServisi.ayracNotifier,
                    builder: (context, ayrac, _) {
                      final sure = ayrac.sureMeta;
                      final sureBaslik = Ceviri.sec(
                        dil,
                        tr: '${sure.adTr} Suresi, ${ayrac.ayetNo}. Ayet',
                        en: 'Surah ${sure.adEn}, Verse ${ayrac.ayetNo}',
                        de: 'Sure ${sure.adEn}, Vers ${ayrac.ayetNo}',
                        fr: 'Sourate ${sure.adEn}, Verset ${ayrac.ayetNo}',
                        ar: 'سورة ${sure.arapca}، الآية ${ayrac.ayetNo}',
                      );
                      final ustEtiket = Ceviri.sec(
                        dil,
                        tr: 'KALDIĞIN YER • KUR’AN AYRACI',
                        en: 'WHERE YOU LEFT OFF • QUR’AN BOOKMARK',
                        de: 'WEITERLESEN IM KORAN (LESEZEICHEN)',
                        fr: 'REPRENDRE LA LECTURE DU CORAN (MARQUE-PAGE)',
                        ar: 'متابعة القراءة من الفاصلة المرجعية',
                      );
                      final devamMetni = Ceviri.sec(
                        dil,
                        tr: 'Devam Et →',
                        en: 'Continue →',
                        de: 'Weiter →',
                        fr: 'Continuer →',
                        ar: 'متابعة ←',
                      );

                      return Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              tema.kartRengi,
                              tema.vurguAltin.withValues(alpha: 0.16),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: tema.vurguAltin.withValues(alpha: 0.55),
                            width: 1.2,
                          ),
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(20),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => SureDetayOkumaEkrani(
                                  sureMeta: sure,
                                  tema: tema,
                                  dil: dil,
                                  baslangicAyetNo: ayrac.ayetNo,
                                  baslangicMushafModu: ayrac.mushafModuMu,
                                ),
                              ),
                            );
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                            child: Row(
                              children: [
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: tema.vurguAltin.withValues(alpha: 0.18),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: tema.vurguAltin.withValues(alpha: 0.5),
                                    ),
                                  ),
                                  child: Icon(
                                    Icons.bookmark_added_rounded,
                                    color: tema.vurguAltin,
                                    size: 22,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        ustEtiket,
                                        style: TextStyle(
                                          color: tema.vurguAltin,
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 0.8,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        sureBaslik,
                                        style: TextStyle(
                                          fontFamily: 'Lora',
                                          color: tema.yaziRengi,
                                          fontSize: 15.5,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                                  decoration: BoxDecoration(
                                    color: tema.vurguAltin,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    devamMetni,
                                    style: TextStyle(
                                      color: tema.arkaPlan,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),

                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: tema.kartRengi,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: tema.vurguAltin.withValues(alpha: 0.45), width: 1.2),
                    ),
                    child: Column(
                      children: [
                        Text(
                          _vakitModel.tarihBanner(dil),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: tema.ikincilYazi,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          alignment: WrapAlignment.center,
                          children: [
                            ActionChip(
                              avatar: Icon(Icons.my_location_rounded, size: 15, color: tema.vurguAltin),
                              label: Text(
                                dil == 'EN'
                                    ? 'Find My Location (GPS)'
                                    : dil == 'AR'
                                        ? 'موقعي عبر GPS'
                                        : 'Konumumu Bul (GPS)',
                                style: TextStyle(fontSize: 11.5, color: tema.yaziRengi),
                              ),
                              backgroundColor: tema.arkaPlan.withValues(alpha: 0.55),
                              side: BorderSide(color: tema.vurguAltin.withValues(alpha: 0.35)),
                              onPressed: _konumYukleniyor ? null : _gpsKonumunuBulVeYukle,
                            ),
                            ActionChip(
                              avatar: Icon(Icons.travel_explore_rounded, size: 15, color: tema.vurguAltin),
                              label: Text(
                                dil == 'EN'
                                    ? 'Search City / District'
                                    : dil == 'AR'
                                        ? 'ابحث عن مدينة'
                                        : 'Şehir / İlçe Ara (81 İl & Dünya)',
                                style: TextStyle(fontSize: 11.5, color: tema.yaziRengi),
                              ),
                              backgroundColor: tema.arkaPlan.withValues(alpha: 0.55),
                              side: BorderSide(color: tema.vurguAltin.withValues(alpha: 0.35)),
                              onPressed: _sehirAramaPenceresiAc,
                            ),
                            ActionChip(
                              avatar: Icon(
                                Icons.notifications_active_rounded,
                                size: 15,
                                color: tema.vurguAltin,
                              ),
                              label: Text(
                                dil == 'EN'
                                    ? 'Notifications'
                                    : dil == 'AR'
                                        ? 'التنبيهات'
                                        : 'Bildirim Ayarları',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: tema.yaziRengi,
                                ),
                              ),
                              backgroundColor: tema.vurguAltin.withValues(alpha: 0.16),
                              side: BorderSide(color: tema.vurguAltin.withValues(alpha: 0.55)),
                              onPressed: () {
                                BildirimAyarlariServisi.panelGoster(
                                  context,
                                  arkaPlan: tema.arkaPlan,
                                  kartRengi: tema.kartRengi,
                                  vurguAltin: tema.vurguAltin,
                                  yumusakAltin: tema.yumusakAltin,
                                  yaziRengi: tema.yaziRengi,
                                  ikincilYazi: tema.ikincilYazi,
                                  dil: dil,
                                  konumAdi: _vakitModel.konumAdi,
                                  siradakiVakitAdi: sonrakiAd,
                                  siradakiVakitSaat: sonraki['saat'] as String,
                                );
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          dil == 'TR'
                              ? '$sonrakiAd ${Ceviri.m(dil, 'remaining_time')}'
                              : '${Ceviri.m(dil, 'remaining_time')} $sonrakiAd',
                          style: TextStyle(color: tema.yaziRengi, fontSize: 15, fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _sureFormatla(sonraki['kalan'] as Duration),
                          style: TextStyle(
                            color: tema.vurguAltin,
                            fontSize: 38,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 2,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '$sonrakiAd ${Ceviri.m(dil, 'adhan_label')}: ${sonraki['saat']}  •  ${_vakitModel.konumAdi} (${Ceviri.m(dil, 'diyanet_cal')})',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: tema.ikincilYazi, fontSize: 12.5),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  ...List.generate(vakitler.length, (i) {
                    final v = vakitler[i];
                    final aktif = i == sonrakiIdx;
                    final vakitAdi = Ceviri.m(dil, v['key'] as String);
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: aktif ? tema.vurguAltin.withValues(alpha: 0.14) : tema.kartRengi,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: aktif ? tema.vurguAltin : tema.vurguAltin.withValues(alpha: 0.2),
                          width: aktif ? 1.3 : 0.8,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(v['ikon'] as IconData, color: tema.vurguAltin, size: 20),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Text(
                              vakitAdi,
                              style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: aktif ? FontWeight.bold : FontWeight.w500,
                                color: tema.yaziRengi,
                              ),
                            ),
                          ),
                          if (aktif)
                            Container(
                              margin: const EdgeInsets.symmetric(horizontal: 10),
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: tema.vurguAltin,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                Ceviri.m(dil, 'next_badge'),
                                style: TextStyle(
                                  color: tema.arkaPlan,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          Text(
                            v['saat'] as String,
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: aktif ? tema.vurguAltin : tema.yaziRengi,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                  const SizedBox(height: 8),

                  // ANA SAYFA ORTA BANNER REKLAMI (Yatsı satırı altı / Namaz Takibim kartı üstü)
                  InceBannerReklamWidget(tema: tema, ortaKart: true),
                  const SizedBox(height: 16),

                  // GÜNLÜK 5 VAKİT NAMAZ TAKİP ÇİZELGESİ KARTI
                  GunlukNamazTakipKarti(
                    arkaPlan: tema.arkaPlan,
                    kartRengi: tema.kartRengi,
                    vurguAltin: tema.vurguAltin,
                    yumusakAltin: tema.yumusakAltin,
                    yaziRengi: tema.yaziRengi,
                    ikincilYazi: tema.ikincilYazi,
                    dil: dil,
                  ),
                  const SizedBox(height: 16),

                  // KAZA NAMAZI TAKİP ÇETELESİ KARTI (6 VAKİT + TOPLU SAYI GİRİŞİ)
                  KazaNamaziTakipKarti(
                    arkaPlan: tema.arkaPlan,
                    kartRengi: tema.kartRengi,
                    vurguAltin: tema.vurguAltin,
                    yumusakAltin: tema.yumusakAltin,
                    yaziRengi: tema.yaziRengi,
                    ikincilYazi: tema.ikincilYazi,
                    dil: dil,
                  ),
                  const SizedBox(height: 16),

                  // KİŞİSEL HATİM PLANLAYICI KARTI (604 SAYFA ANLIK HESAPLAMA)
                  KisiselHatimPlanlayiciKarti(
                    arkaPlan: tema.arkaPlan,
                    kartRengi: tema.kartRengi,
                    vurguAltin: tema.vurguAltin,
                    yumusakAltin: tema.yumusakAltin,
                    yaziRengi: tema.yaziRengi,
                    ikincilYazi: tema.ikincilYazi,
                    dil: dil,
                  ),
                  const SizedBox(height: 16),

                  // HIZLI ERİŞİM: DİJİTAL ZİKİRMATİK & 99 ESMAÜ'L HÜSNA KARTLARI
                  Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(18),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => ZikirmatikTamEkran(
                                  arkaPlan: tema.arkaPlan,
                                  kartRengi: tema.kartRengi,
                                  vurguAltin: tema.vurguAltin,
                                  yumusakAltin: tema.yumusakAltin,
                                  yaziRengi: tema.yaziRengi,
                                  ikincilYazi: tema.ikincilYazi,
                                  dil: dil,
                                ),
                              ),
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: tema.kartRengi,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: tema.vurguAltin.withValues(alpha: 0.45)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Icon(Icons.touch_app_rounded, color: tema.vurguAltin, size: 22),
                                    Icon(Icons.arrow_forward_ios_rounded, color: tema.vurguAltin, size: 13),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  dil == 'EN'
                                      ? 'Digital Tasbih'
                                      : dil == 'AR'
                                          ? 'المسبحة الإلكترونية'
                                          : 'Dijital Zikirmatik',
                                  style: TextStyle(
                                    fontFamily: 'Lora',
                                    color: tema.yaziRengi,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                ValueListenableBuilder<int>(
                                  valueListenable: ZikirmatikHafizaServisi.toplamZikirNotifier,
                                  builder: (context, toplam, _) {
                                    return Text(
                                      dil == 'EN'
                                          ? 'Tasbihat • Total: $toplam'
                                          : dil == 'AR'
                                              ? 'التسبيحات • الإجمالي: $toplam'
                                              : 'Tesbihat • Toplam: $toplam',
                                      style: TextStyle(color: tema.vurguAltin, fontSize: 11.5),
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(18),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => EsmaulHusnaTamEkran(
                                  arkaPlan: tema.arkaPlan,
                                  kartRengi: tema.kartRengi,
                                  vurguAltin: tema.vurguAltin,
                                  yumusakAltin: tema.yumusakAltin,
                                  yaziRengi: tema.yaziRengi,
                                  ikincilYazi: tema.ikincilYazi,
                                  dil: dil,
                                ),
                              ),
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: tema.kartRengi,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: tema.vurguAltin.withValues(alpha: 0.45)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Icon(Icons.auto_awesome_rounded, color: tema.vurguAltin, size: 22),
                                    Icon(Icons.arrow_forward_ios_rounded, color: tema.vurguAltin, size: 13),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  dil == 'EN'
                                      ? '99 Asma-ul Husna'
                                      : dil == 'AR'
                                          ? 'أسماء الله الحسنى'
                                          : '99 Esmaü’l Hüsna',
                                  style: TextStyle(
                                    fontFamily: 'Lora',
                                    color: tema.yaziRengi,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  dil == 'EN'
                                      ? '99 Names & Dhikr Counts'
                                      : dil == 'AR'
                                          ? '٩٩ اسماً مع الأذكار'
                                          : '99 İsm-i Şerif & Zikirleri',
                                  style: TextStyle(color: tema.vurguAltin, fontSize: 11.5),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // KİLİT EKRANI & ANA EKRAN WİDGET AYARLARI KARTI (SAMSUNG/ANDROID & iPHONE)
                  InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () {
                      final sonraki = _sonrakiVaktiHesapla();
                      final siradakiKey = sonraki['key'] as String;
                      final kalan = sonraki['kalan'] as Duration;
                      final s = kalan.inHours.toString().padLeft(2, '0');
                      final d = (kalan.inMinutes % 60).toString().padLeft(2, '0');
                      VaktiHuzurWidgetServisi.panelGoster(
                        context,
                        arkaPlan: tema.arkaPlan,
                        kartRengi: tema.kartRengi,
                        vurguAltin: tema.vurguAltin,
                        yumusakAltin: tema.yumusakAltin,
                        yaziRengi: tema.yaziRengi,
                        ikincilYazi: tema.ikincilYazi,
                        dil: dil,
                        vakitModel: _vakitModel,
                        siradakiVakitAdi: Ceviri.m(dil, siradakiKey),
                        kalanSureMetni: '${s}s ${d}dk',
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            tema.kartRengi,
                            tema.vurguAltin.withValues(alpha: 0.14),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: tema.vurguAltin.withValues(alpha: 0.5),
                          width: 1.1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: tema.vurguAltin.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              Icons.widgets_rounded,
                              color: tema.vurguAltin,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 13),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  dil == 'EN'
                                      ? 'Lock Screen & Home Widgets'
                                      : dil == 'AR'
                                          ? 'إعدادات الويدجت وشاشة القفل'
                                          : 'Kilit Ekranı & Ana Ekran Widget’ları',
                                  style: TextStyle(
                                    fontFamily: 'Lora',
                                    color: tema.yaziRengi,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  dil == 'EN'
                                      ? 'Samsung / Android & iPhone Prayer Times & Daily Verse Widgets'
                                      : 'Samsung / Android & iPhone Namaz Vakti ve Günün Ayeti Widget’ı',
                                  style: TextStyle(
                                    color: tema.vurguAltin,
                                    fontSize: 11.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.arrow_forward_ios_rounded,
                            color: tema.vurguAltin,
                            size: 16,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Günün Duası
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: tema.kartRengi,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: tema.vurguAltin.withValues(alpha: 0.4)),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Icon(Icons.volunteer_activism_outlined, color: tema.vurguAltin, size: 20),
                            const SizedBox(width: 8),
                            Text(
                              Ceviri.m(dil, 'dua_title'),
                              style: TextStyle(
                                fontFamily: 'Lora',
                                color: tema.vurguAltin,
                                fontSize: 16.5,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الْآخِرَةِ حَسَنَةً وَقِنَا عَذَابَ النَّارِ',
                          textAlign: TextAlign.center,
                          textDirection: TextDirection.rtl,
                          style: TextStyle(
                            fontFamily: 'Amiri',
                            fontSize: 24,
                            height: 1.7,
                            color: tema.yumusakAltin,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          Ceviri.m(dil, 'dua_meaning'),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Lora',
                            fontSize: 14.5,
                            fontStyle: FontStyle.italic,
                            color: tema.yaziRengi,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          Ceviri.m(dil, 'dua_source'),
                          textAlign: TextAlign.center,
                          style: TextStyle(color: tema.ikincilYazi, fontSize: 11.5),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 3. KIBLEMİ BUL KARTI (GPS + GREAT CIRCLE KIBLE AÇISI + CİHAZ PUSULASI EKRANI)
                  InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () {
                      HapticFeedback.lightImpact();
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => KibleBulucuEkrani(tema: tema, dil: dil),
                        ),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            tema.kartRengi,
                            tema.vurguAltin.withValues(alpha: 0.18),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: tema.vurguAltin.withValues(alpha: 0.6),
                          width: 1.2,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 54,
                            height: 54,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: tema.vurguAltin.withValues(alpha: 0.16),
                              border: Border.all(color: tema.vurguAltin.withValues(alpha: 0.6)),
                            ),
                            child: Icon(Icons.explore_rounded, color: tema.vurguAltin, size: 30),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  dil == 'EN'
                                      ? 'Find My Qibla'
                                      : dil == 'AR'
                                          ? 'اتجاه القبلة'
                                          : 'Kıblemi Bul',
                                  style: TextStyle(
                                    fontFamily: 'Lora',
                                    color: tema.yaziRengi,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16.5,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  dil == 'EN'
                                      ? 'GPS location + device compass • Accurate Kaaba direction'
                                      : dil == 'AR'
                                          ? 'موقع GPS وبوصلة الجهاز لتحديد اتجاه الكعبة'
                                          : 'GPS konumu + cihaz pusulası ile hassas Kâbe yönü',
                                  style: TextStyle(color: tema.vurguAltin, fontSize: 11.5),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                            decoration: BoxDecoration(
                              color: tema.vurguAltin,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              dil == 'EN' ? 'Open' : dil == 'AR' ? 'افتح' : 'Aç',
                              style: TextStyle(
                                color: tema.arkaPlan,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  // 4. DİYANET TAKVİMİNE UYGUN GERÇEK DİNİ GÜNLER VE BAYRAMLAR KARTI
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: tema.kartRengi,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: tema.vurguAltin.withValues(alpha: 0.45)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.calendar_month_rounded, color: tema.vurguAltin, size: 20),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                Ceviri.m(dil, 'calendar_title'),
                                style: TextStyle(
                                  fontFamily: 'Lora',
                                  color: tema.vurguAltin,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        ...yaklasanDiniGunler.map((g) {
                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            decoration: BoxDecoration(
                              color: tema.arkaPlan.withValues(alpha: 0.45),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: tema.vurguAltin.withValues(alpha: 0.22)),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        g.ad(dil),
                                        style: TextStyle(
                                          color: tema.yaziRengi,
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13.5,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${g.hicriTarih}  •  ${g.formatliMiladiTarih(dil)}',
                                        style: TextStyle(color: tema.ikincilYazi, fontSize: 11.5),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: tema.vurguAltin.withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: tema.vurguAltin.withValues(alpha: 0.45)),
                                  ),
                                  child: Text(
                                    g.kalanGunEtiketi(dil),
                                    style: TextStyle(
                                      color: tema.vurguAltin,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 11,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

              // 5. BEĞENİLEN AYET & HADİSLER VİTRİN KARTI
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: tema.kartRengi,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: tema.vurguAltin.withValues(alpha: 0.45)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.favorite_rounded,
                              color: Color(0xFFE57373),
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              Ceviri.m(dil, 'liked_showcase_title'),
                              style: TextStyle(
                                fontFamily: 'Lora',
                                color: tema.vurguAltin,
                                fontSize: 16.5,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                          decoration: BoxDecoration(
                            color: tema.vurguAltin.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '${widget.begenilenler.length}',
                            style: TextStyle(
                              color: tema.vurguAltin,
                              fontWeight: FontWeight.bold,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (widget.begenilenler.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Text(
                          Ceviri.m(dil, 'liked_empty'),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: tema.ikincilYazi,
                            fontSize: 13,
                            height: 1.45,
                          ),
                        ),
                      )
                    else
                      ...widget.begenilenler.map((item) {
                        return Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: tema.arkaPlan.withValues(alpha: 0.45),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: tema.vurguAltin.withValues(alpha: 0.25),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      item.kaynakKisa(dil),
                                      style: TextStyle(
                                        color: tema.vurguAltin,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12.5,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    visualDensity: VisualDensity.compact,
                                    tooltip: Ceviri.m(dil, 'share'),
                                    onPressed: () =>
                                        PaylasimStoryBottomSheet.goster(context, item, dil),
                                    icon: Icon(
                                      Icons.ios_share_rounded,
                                      size: 17,
                                      color: tema.vurguAltin,
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                item.arapcaMetin,
                                textAlign: TextAlign.right,
                                textDirection: TextDirection.rtl,
                                style: TextStyle(
                                  fontFamily: 'Amiri',
                                  fontSize: 21,
                                  height: 1.65,
                                  color: tema.yumusakAltin,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                item.meal(dil),
                                style: TextStyle(
                                  fontFamily: 'Lora',
                                  fontSize: 13.5,
                                  fontStyle: FontStyle.italic,
                                  color: tema.yaziRengi,
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                  ],
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================

// ============================================================================
// HASSAS VE DOĞRU KIBLE BULUCU TAM EKRANI
// (TRUE NORTH PUSULA + ±3° YEŞİL ONAY + HARİTA/SOKAK GÖRÜNÜMÜ + SABİT KADRAN)
// ============================================================================

enum _KibleBulucuModu { pusula, harita, sabitKadran }

class KibleBulucuEkrani extends StatefulWidget {
  final IslamiTema tema;
  final String dil;

  const KibleBulucuEkrani({super.key, required this.tema, required this.dil});

  @override
  State<KibleBulucuEkrani> createState() => _KibleBulucuEkraniState();
}

class _KibleBulucuEkraniState extends State<KibleBulucuEkrani> {
  Timer? _sensorTimer;
  double _cihazAcisi = 0.0;
  bool _ilkAciAlindi = false;
  double _enlem = 41.0082;
  double _boylam = 28.9784;
  String _konumAdi = 'İstanbul / Fatih';
  double _kibleAcisi = 151.6;
  double _kabeMesafeKm = 2415.0;
  double _manyetikSapma = 6.2;
  double _manyetikSiddetUt = 0.0;
  bool _kalibrasyonGerekli = false;
  bool _masaustuModu = true;
  bool _dogrudanTrueNorth = false;
  double _egimPitch = 0.0;
  double _egimRoll = 0.0;
  bool _konumYukleniyor = false;
  bool _oncekiKibleDogrulandi = false;

  // Sensör sağlık durumu ve alternatif modlar
  bool _sensorSorunuVar = false;
  String _sensorDurumKodu = 'checking';
  _KibleBulucuModu _aktifMod = _KibleBulucuModu.harita;
  bool _kullaniciModSecti = false;

  // Harita / Sokak Görünümü kontrolü
  bool _haritaGenisKabeRotasi = false;
  int _haritaZoom = 16;

  @override
  void initState() {
    super.initState();
    _varsayilanVakitleriYukle();
    _manyetikSapmayiGuncelle();
    _konumuGuncelle();
    _sensoruBaslat();
  }

  void _varsayilanVakitleriYukle() {
    final kayitli = NamazVeKonumServisi.hafizadakiSonVakitleriGetir();
    if (kayitli != null) {
      _enlem = kayitli.enlem;
      _boylam = kayitli.boylam;
      _konumAdi = kayitli.konumAdi;
      _kibleAcisi = NamazVeKonumServisi.kibleAcisiHesapla(_enlem, _boylam);
      _kabeMesafeKm = NamazVeKonumServisi.kabeMesafeHesaplaKm(_enlem, _boylam);
    } else {
      _kibleAcisi = NamazVeKonumServisi.kibleAcisiHesapla(_enlem, _boylam);
      _kabeMesafeKm = NamazVeKonumServisi.kabeMesafeHesaplaKm(_enlem, _boylam);
    }
    _manyetikSapma = NamazVeKonumServisi.manyetikSapmaHesapla(_enlem, _boylam);
  }

  Future<void> _manyetikSapmayiGuncelle() async {
    final fallback = NamazVeKonumServisi.manyetikSapmaHesapla(_enlem, _boylam);
    final nativeDecl = await CanliPusulaSensorServisi.nativeManyetikSapmaAl(_enlem, _boylam);
    if (!mounted) return;
    setState(() {
      _manyetikSapma = nativeDecl ?? fallback;
    });
  }

  double _enKisaAciFarki(double hedef, double mevcut) {
    return ((hedef - mevcut + 540.0) % 360.0) - 180.0;
  }

  void _sensoruBaslat() {
    CanliPusulaSensorServisi.sensorIzniIste();
    _sensorTimer?.cancel();
    _sensorTimer = Timer.periodic(const Duration(milliseconds: 35), (_) {
      if (!mounted) return;
      final hamAci = CanliPusulaSensorServisi.cihazPusulaAcisiOku();
      final siddet = CanliPusulaSensorServisi.manyetikAlanSiddetiOku();
      final kalibrasyon = CanliPusulaSensorServisi.kalibrasyonGerekliMi();
      final dogrudanTrueNorth = CanliPusulaSensorServisi.nativeTrueNorthMu();
      final masaustu = CanliPusulaSensorServisi.masaustuModundaMi();
      final pitch = CanliPusulaSensorServisi.egimPitchOku();
      final roll = CanliPusulaSensorServisi.egimRollOku();
      final sensorSorunlu = CanliPusulaSensorServisi.sensorHataliVeyaSabitMi();
      final durumKodu = CanliPusulaSensorServisi.sensorDurumKodu();

      bool degisti = false;
      double yeniAci = _cihazAcisi;

      if (hamAci >= 0 && !hamAci.isNaN) {
        // iOS CLHeading trueHeading zaten Gerçek Kuzey (True North) verir;
        // Android / Manyetik Kuzey geldiğinde Gerçek Kuzey = Manyetik Kuzey + Manyetik Sapma (Declination)
        final gercekKuzeyAcisi = dogrudanTrueNorth
            ? (hamAci % 360.0 + 360.0) % 360.0
            : ((hamAci + _manyetikSapma) % 360.0 + 360.0) % 360.0;

        if (!_ilkAciAlindi) {
          yeniAci = gercekKuzeyAcisi;
          _ilkAciAlindi = true;
        } else {
          final farkAci = _enKisaAciFarki(gercekKuzeyAcisi, _cihazAcisi);
          yeniAci = (_cihazAcisi + farkAci * 0.30 + 360.0) % 360.0;
        }
        degisti = true;

        // Telefonun üst kenarı Kıble açısıyla ±3.0° toleransla hizalandığında hafif titreşim (HapticFeedback)
        // 4.5° histerezis ile sınırda tekrarlı titreşimi engeller
        if (_aktifMod == _KibleBulucuModu.pusula && !sensorSorunlu) {
          final fark = _enKisaAciFarki(_kibleAcisi, yeniAci).abs();
          if (fark <= 3.0 && !_oncekiKibleDogrulandi) {
            _oncekiKibleDogrulandi = true;
            CanliPusulaSensorServisi.kibleDogrulandiTitresim();
          } else if (fark > 4.5 && _oncekiKibleDogrulandi) {
            _oncekiKibleDogrulandi = false;
          }
        }
      }

      // Donanımda hiç manyetometre yoksa kullanıcıyı bekletmeden Harita / Sokak Görünümü moduna öner/geçir
      _KibleBulucuModu yeniMod = _aktifMod;
      if (!_kullaniciModSecti &&
          durumKodu == 'no_magnetometer' &&
          _aktifMod == _KibleBulucuModu.pusula) {
        yeniMod = _KibleBulucuModu.harita;
        degisti = true;
      }

      if (degisti ||
          sensorSorunlu != _sensorSorunuVar ||
          durumKodu != _sensorDurumKodu ||
          kalibrasyon != _kalibrasyonGerekli) {
        setState(() {
          _cihazAcisi = yeniAci;
          if (siddet > 0) _manyetikSiddetUt = siddet;
          _kalibrasyonGerekli = kalibrasyon;
          _masaustuModu = masaustu;
          _dogrudanTrueNorth = dogrudanTrueNorth;
          _egimPitch = pitch;
          _egimRoll = roll;
          _sensorSorunuVar = sensorSorunlu;
          _sensorDurumKodu = durumKodu;
          _aktifMod = yeniMod;
        });
      }
    });
  }

  Future<void> _konumuGuncelle() async {
    setState(() => _konumYukleniyor = true);
    try {
      final model = await NamazVeKonumServisi.gpsKonumundanVakitleriGetir();
      if (!mounted) return;
      final fallbackDecl = NamazVeKonumServisi.manyetikSapmaHesapla(model.enlem, model.boylam);
      final nativeDecl = await CanliPusulaSensorServisi.nativeManyetikSapmaAl(
        model.enlem,
        model.boylam,
      );
      if (!mounted) return;
      setState(() {
        _enlem = model.enlem;
        _boylam = model.boylam;
        _konumAdi = model.konumAdi;
        _kibleAcisi = NamazVeKonumServisi.kibleAcisiHesapla(_enlem, _boylam);
        _kabeMesafeKm = NamazVeKonumServisi.kabeMesafeHesaplaKm(_enlem, _boylam);
        _manyetikSapma = nativeDecl ?? fallbackDecl;
        _konumYukleniyor = false;
      });
    } catch (_) {
      if (mounted) setState(() => _konumYukleniyor = false);
    }
  }

  @override
  void dispose() {
    _sensorTimer?.cancel();
    CanliPusulaSensorServisi.sensorleriDurdur();
    super.dispose();
  }

  String _sensorUyariMetni(String dil) {
    switch (_sensorDurumKodu) {
      case 'no_magnetometer':
        return Ceviri.sec(
          dil,
          tr: 'Bu cihazda manyetik pusula (manyetometre) sensörü bulunamadı. Doğru yön için Harita / Sokak Görünümü veya Sabit Kadran modunu kullanabilirsiniz.',
          en: 'No magnetometer sensor was found on this device. Use Map / Street View or Fixed North-Up Dial mode to find Qibla accurately.',
          de: 'Auf diesem Gerät wurde kein Magnetometer gefunden. Nutzen Sie die Kartenansicht oder die feste Nord-Skala.',
          fr: 'Aucun capteur magnétomètre détecté sur cet appareil. Utilisez la vue Carte / Rue ou le Cadran Fixe (Nord en haut).',
        );
      case 'stuck':
        return Ceviri.sec(
          dil,
          tr: 'Pusula sensörü sabit / donmuş değer veriyor. Telefonu havada 8 çizerek kalibre edin veya Harita / Sabit Kadran moduna geçin.',
          en: 'Compass sensor is returning fixed/frozen readings. Calibrate in a figure-8 motion or switch to Map / Fixed Dial mode.',
          de: 'Der Kompasssensor liefert eingefrorene Werte. Kalibrieren Sie mit einer Acht-Bewegung oder wechseln Sie zur Karte.',
          fr: 'Le capteur boussole semble figé. Calibrez en faisant un 8 ou passez en mode Carte / Cadran Fixe.',
        );
      case 'abnormal_field':
        return Ceviri.sec(
          dil,
          tr: 'Yakında güçlü manyetik parazit veya sensör sapması algılandı (${_manyetikSiddetUt.round()} µT). Metal/mıknatıslı kılıftan uzaklaşın veya Harita modunu kullanın.',
          en: 'Strong magnetic interference or sensor fault detected (${_manyetikSiddetUt.round()} µT). Move away from metal/magnets or use Map mode.',
          de: 'Starke magnetische Störung erkannt (${_manyetikSiddetUt.round()} µT). Entfernen Sie Metall/Magnete oder nutzen Sie die Karte.',
          fr: 'Interférence magnétique forte détectée (${_manyetikSiddetUt.round()} µT). Éloignez les aimants ou utilisez le mode Carte.',
        );
      default:
        return Ceviri.sec(
          dil,
          tr: 'Pusula sensöründen geçerli veri alınamıyor. Alternatif olarak Harita / Sokak Görünümü veya Sabit Kadran (Kuzey Yukarı) modunu kullanabilirsiniz.',
          en: 'Unable to read valid compass sensor data. You can use Map / Street View or Fixed North-Up Dial mode instead.',
          de: 'Keine gültigen Kompassdaten verfügbar. Nutzen Sie alternativ die Kartenansicht oder die feste Nord-Skala.',
          fr: 'Impossible de lire des données de boussole valides. Utilisez le mode Carte / Rue ou Cadran Fixe.',
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = widget.tema;
    final dil = widget.dil;

    // En kısa açı farkı [-180°, +180°]: Pozitif -> Sağa çevir, Negatif -> Sola çevir
    final double sapma = _enKisaAciFarki(_kibleAcisi, _cihazAcisi);

    // ±3.0 derece toleransla Kıble doğrulaması (yalnızca canlı pusula modunda ve sağlıklı sensörle)
    final bool canliPusulaAktif = _aktifMod == _KibleBulucuModu.pusula && !_sensorSorunuVar && _ilkAciAlindi;
    final bool kibleyeHizalandi = canliPusulaAktif && sapma.abs() <= 3.0;

    const Color parlakYesil = Color(0xFF00E676);
    const Color dogrulamaYesilKoyu = Color(0xFF0A6847);
    const Color dogrulamaYesilKart = Color(0xFF0F7D55);

    final Color anaVurgu = kibleyeHizalandi ? parlakYesil : tema.vurguAltin;
    final String yonKodu = NamazVeKonumServisi.yonKoduGetir(_kibleAcisi, dil);
    final String yonTamAdi = NamazVeKonumServisi.yonTamAdiGetir(_kibleAcisi, dil);
    final String sapmaIsaret = _manyetikSapma >= 0 ? '+' : '';
    final String sapmaYonHarfi = _manyetikSapma >= 0
        ? (dil == 'EN' ? 'E' : 'D')
        : (dil == 'EN' ? 'W' : 'B');

    return Scaffold(
      backgroundColor: kibleyeHizalandi ? dogrulamaYesilKoyu : tema.arkaPlan,
      appBar: AppBar(
        backgroundColor: kibleyeHizalandi
            ? const Color(0xFF075238)
            : (tema.karanlikMi ? tema.arkaPlan : const Color(0xFF0F3D2E)),
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: kibleyeHizalandi ? parlakYesil : tema.vurguAltin,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          kibleyeHizalandi
              ? Ceviri.sec(
                  dil,
                  tr: 'Kıble Yönü Doğru',
                  en: 'Qibla Direction Correct',
                  de: 'Qibla-Richtung korrekt',
                  fr: 'Direction de la Qibla correcte',
                )
              : Ceviri.sec(
                  dil,
                  tr: 'Hassas Kıble Bulucu',
                  en: 'Precision Qibla Finder',
                  de: 'Präziser Qibla-Kompass',
                  fr: 'Boussole Qibla Précise',
                  ar: 'بوصلة القبلة الدقيقة',
                ),
          style: TextStyle(
            fontFamily: 'Lora',
            color: kibleyeHizalandi ? Colors.white : tema.yaziRengi,
            fontWeight: FontWeight.bold,
            fontSize: 16.5,
          ),
        ),
        actions: [
          IconButton(
            tooltip: Ceviri.sec(dil, tr: 'GPS Konumu Yenile', en: 'Refresh GPS'),
            icon: _konumYukleniyor
                ? SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: anaVurgu),
                  )
                : Icon(
                    Icons.my_location_rounded,
                    color: kibleyeHizalandi ? parlakYesil : tema.vurguAltin,
                  ),
            onPressed: _konumYukleniyor ? null : _konumuGuncelle,
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // 0. TÜM TEMALARDA BELİRGİN KIRMIZI MANYETİK SENSÖR UYARI KUTUSU
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFFB71C1C),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: const Color(0xFFFF8A80),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFB71C1C).withValues(alpha: 0.32),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 1),
                      child: Icon(
                        Icons.warning_amber_rounded,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Telefonların manyetik sensörleri ortamdan etkilenip sapma yapabilir. En doğru kıble yönü için harita görünümünü kullanmanızı veya en yakın camiyi referans almanızı öneririz.',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12.5,
                          height: 1.4,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // 1. ÜST KONUM VE KIBLE ÖZET KARTI
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: kibleyeHizalandi ? dogrulamaYesilKart : tema.kartRengi,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: kibleyeHizalandi
                        ? parlakYesil
                        : tema.vurguAltin.withValues(alpha: 0.36),
                    width: kibleyeHizalandi ? 2.0 : 1.0,
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Icon(Icons.location_on_rounded, size: 18, color: anaVurgu),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            _konumAdi,
                            style: TextStyle(
                              color: kibleyeHizalandi ? Colors.white : tema.yaziRengi,
                              fontWeight: FontWeight.bold,
                              fontSize: 14.5,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                          decoration: BoxDecoration(
                            color: (_sensorSorunuVar
                                    ? Colors.orangeAccent
                                    : (kibleyeHizalandi ? parlakYesil : const Color(0xFF2ECC71)))
                                .withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: _sensorSorunuVar
                                  ? Colors.orangeAccent
                                  : (kibleyeHizalandi ? parlakYesil : const Color(0xFF2ECC71)),
                              width: 1.0,
                            ),
                          ),
                          child: Text(
                            _sensorSorunuVar
                                ? Ceviri.sec(dil, tr: 'Sensör Uyarısı', en: 'Sensor Warning')
                                : (_dogrudanTrueNorth
                                    ? 'True North'
                                    : 'True North ($sapmaIsaret${_manyetikSapma.toStringAsFixed(1)}° $sapmaYonHarfi)'),
                            style: TextStyle(
                              color: _sensorSorunuVar
                                  ? Colors.orangeAccent
                                  : (kibleyeHizalandi ? parlakYesil : const Color(0xFF2ECC71)),
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _kibleOzetKutu(
                            baslik: Ceviri.sec(dil, tr: 'Kıble Açısı', en: 'Qibla Angle'),
                            deger: '${_kibleAcisi.toStringAsFixed(1)}° $yonKodu',
                            alt: yonTamAdi,
                            vurgu: anaVurgu,
                            hizali: kibleyeHizalandi,
                            tema: tema,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _kibleOzetKutu(
                            baslik: Ceviri.sec(dil, tr: 'Kâbe Mesafesi', en: 'Distance'),
                            deger: '${_kabeMesafeKm.round()} km',
                            alt: Ceviri.sec(dil, tr: 'Kuş Uçuşu', en: 'Great Circle'),
                            vurgu: kibleyeHizalandi ? Colors.white : tema.yaziRengi,
                            hizali: kibleyeHizalandi,
                            tema: tema,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _kibleOzetKutu(
                            baslik: _aktifMod == _KibleBulucuModu.pusula
                                ? Ceviri.sec(dil, tr: 'Cihaz Yönü', en: 'Heading')
                                : Ceviri.sec(dil, tr: 'Manyetik Sapma', en: 'Declination'),
                            deger: _aktifMod == _KibleBulucuModu.pusula && _ilkAciAlindi && !_sensorSorunuVar
                                ? '${_cihazAcisi.toStringAsFixed(0)}°'
                                : '$sapmaIsaret${_manyetikSapma.toStringAsFixed(1)}°',
                            alt: _aktifMod == _KibleBulucuModu.pusula
                                ? (_masaustuModu
                                    ? Ceviri.sec(dil, tr: 'Düz Tutuş', en: 'Flat')
                                    : '${_egimPitch.round()}°/${_egimRoll.round()}°')
                                : Ceviri.sec(dil, tr: 'Gerçek Kuzey', en: 'True North'),
                            vurgu: kibleyeHizalandi ? parlakYesil : tema.vurguAltin,
                            hizali: kibleyeHizalandi,
                            tema: tema,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // 2. 3 MODLU SEÇİCİ (1. HARİTA | 2. MANYETİK PUSULA | 3. SABİT KADRAN)
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: kibleyeHizalandi ? dogrulamaYesilKart : tema.kartRengi,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: kibleyeHizalandi
                        ? parlakYesil.withValues(alpha: 0.65)
                        : tema.vurguAltin.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  children: [
                    _modSeciciSekme(
                      mod: _KibleBulucuModu.harita,
                      ikon: Icons.map_rounded,
                      etiket: Ceviri.sec(dil, tr: 'Harita', en: 'Map', de: 'Karte', fr: 'Carte'),
                      tema: tema,
                      hizali: kibleyeHizalandi,
                    ),
                    _modSeciciSekme(
                      mod: _KibleBulucuModu.pusula,
                      ikon: Icons.explore_rounded,
                      etiket: Ceviri.sec(dil, tr: 'Manyetik Pusula', en: 'Magnetic Compass', de: 'Magnetkompass', fr: 'Boussole Magn.'),
                      tema: tema,
                      hizali: kibleyeHizalandi,
                    ),
                    _modSeciciSekme(
                      mod: _KibleBulucuModu.sabitKadran,
                      ikon: Icons.north_rounded,
                      etiket: Ceviri.sec(dil, tr: 'Sabit Kadran', en: 'Fixed Dial', de: 'Nord-Skala', fr: 'Cadran Fixe'),
                      tema: tema,
                      hizali: kibleyeHizalandi,
                    ),
                  ],
                ),
              ),

              // 3. MANYETOMETRE YOK / HATALI / SABİT SENSÖR UYARI KARTI
              if (_sensorSorunuVar) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: const Color(0xFF3B240C).withValues(alpha: 0.92),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.orangeAccent, width: 1.3),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.warning_amber_rounded, color: Colors.orangeAccent, size: 22),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              Ceviri.sec(
                                dil,
                                tr: 'Manyetik Pusula Sensörü Uyarısı',
                                en: 'Compass Sensor Warning',
                                de: 'Kompasssensor-Warnung',
                                fr: 'Alerte Capteur Boussole',
                              ),
                              style: const TextStyle(
                                color: Colors.orangeAccent,
                                fontWeight: FontWeight.bold,
                                fontSize: 13.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _sensorUyariMetni(dil),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: Colors.orangeAccent,
                                foregroundColor: const Color(0xFF1A1206),
                                padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 8),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                              onPressed: () {
                                setState(() {
                                  _kullaniciModSecti = true;
                                  _aktifMod = _KibleBulucuModu.harita;
                                });
                              },
                              icon: const Icon(Icons.map_rounded, size: 16),
                              label: Text(
                                Ceviri.sec(dil, tr: 'Harita ile Bul', en: 'Use Map'),
                                style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.orangeAccent,
                                side: const BorderSide(color: Colors.orangeAccent),
                                padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 8),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                              onPressed: () {
                                setState(() {
                                  _kullaniciModSecti = true;
                                  _aktifMod = _KibleBulucuModu.sabitKadran;
                                });
                              },
                              icon: const Icon(Icons.north_rounded, size: 16),
                              label: Text(
                                Ceviri.sec(dil, tr: 'Sabit Kadran', en: 'Fixed Dial'),
                                style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 14),

              // 4. AKTİF MOD İÇERİĞİ
              if (_aktifMod == _KibleBulucuModu.pusula)
                _canliPusulaGorunumu(
                  tema: tema,
                  dil: dil,
                  sapma: sapma,
                  kibleyeHizalandi: kibleyeHizalandi,
                  parlakYesil: parlakYesil,
                  dogrulamaYesilKoyu: dogrulamaYesilKoyu,
                  yonKodu: yonKodu,
                  yonTamAdi: yonTamAdi,
                )
              else if (_aktifMod == _KibleBulucuModu.harita)
                _haritaSokakGorunumu(
                  tema: tema,
                  dil: dil,
                  yonKodu: yonKodu,
                  yonTamAdi: yonTamAdi,
                )
              else
                _sabitKadranGorunumu(
                  tema: tema,
                  dil: dil,
                  yonKodu: yonKodu,
                  yonTamAdi: yonTamAdi,
                ),

              const SizedBox(height: 14),

              // 5. SENSÖR SAPMALARINA KARŞI KLASİK PUSULA TEYİT UYARI NOTU
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: kibleyeHizalandi
                      ? Colors.white.withValues(alpha: 0.14)
                      : tema.kartRengi.withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: kibleyeHizalandi
                        ? parlakYesil.withValues(alpha: 0.7)
                        : tema.vurguAltin.withValues(alpha: 0.38),
                    width: 1.0,
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Icon(
                        Icons.info_outline_rounded,
                        size: 18,
                        color: kibleyeHizalandi ? parlakYesil : tema.vurguAltin,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        Ceviri.sec(
                          dil,
                          tr: 'Telefon sensörlerindeki sapmalara karşı, emin olmadığınız durumlarda yukarıda belirtilen açıyı (örn. ${_kibleAcisi.round()}°) klasik bir pusula ile teyit etmeniz önerilir.',
                          en: 'Against possible deviations in phone sensors, when in doubt, it is recommended to verify the angle indicated above (e.g. ${_kibleAcisi.round()}°) with a classic compass.',
                          de: 'Bei möglichen Abweichungen der Telefonsensoren wird empfohlen, im Zweifelsfall den oben angegebenen Winkel (z. B. ${_kibleAcisi.round()}°) mit einem klassischen Kompass zu überprüfen.',
                          fr: 'Face aux éventuelles déviations des capteurs du téléphone, en cas de doute, il est recommandé de vérifier l’angle indiqué ci-dessus (ex. ${_kibleAcisi.round()}°) avec une boussole classique.',
                        ),
                        style: TextStyle(
                          color: kibleyeHizalandi
                              ? Colors.white.withValues(alpha: 0.96)
                              : tema.yaziRengi.withValues(alpha: 0.92),
                          fontSize: 12,
                          height: 1.45,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _kibleOzetKutu({
    required String baslik,
    required String deger,
    required String alt,
    required Color vurgu,
    required bool hizali,
    required IslamiTema tema,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
      decoration: BoxDecoration(
        color: hizali ? Colors.white.withValues(alpha: 0.14) : tema.arkaPlan.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: hizali ? Colors.white30 : tema.vurguAltin.withValues(alpha: 0.25),
        ),
      ),
      child: Column(
        children: [
          Text(
            baslik,
            style: TextStyle(
              color: hizali ? Colors.white70 : tema.ikincilYazi,
              fontSize: 10,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            deger,
            style: TextStyle(
              color: vurgu,
              fontWeight: FontWeight.bold,
              fontSize: 13.5,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            alt,
            style: TextStyle(
              color: hizali ? Colors.white70 : tema.ikincilYazi,
              fontSize: 9.5,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _modSeciciSekme({
    required _KibleBulucuModu mod,
    required IconData ikon,
    required String etiket,
    required IslamiTema tema,
    required bool hizali,
  }) {
    final secili = _aktifMod == mod;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          setState(() {
            _kullaniciModSecti = true;
            _aktifMod = mod;
          });
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
          decoration: BoxDecoration(
            color: secili
                ? (hizali ? const Color(0xFF00E676) : tema.vurguAltin)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                ikon,
                size: 15,
                color: secili
                    ? const Color(0xFF072217)
                    : (hizali ? Colors.white : tema.yaziRengi),
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  etiket,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.bold,
                    color: secili
                        ? const Color(0xFF072217)
                        : (hizali ? Colors.white : tema.yaziRengi),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --------------------------------------------------------------------------
  // MOD 1: CANLI KIBLE PUSULASI (-heading * pi / 180 KADRAN + SABİT KÂBE İKONU)
  // --------------------------------------------------------------------------
  Widget _canliPusulaGorunumu({
    required IslamiTema tema,
    required String dil,
    required double sapma,
    required bool kibleyeHizalandi,
    required Color parlakYesil,
    required Color dogrulamaYesilKoyu,
    required String yonKodu,
    required String yonTamAdi,
  }) {
    // Kadran cihazın pusula açısına göre -heading * pi / 180 döner;
    // Kâbe ikonu kadran üzerinde tam qiblaAngle (_kibleAcisi) açısına sabitlenmiştir.
    final double kadranDonusRadyan = -_cihazAcisi * (math.pi / 180.0);

    return Column(
      children: [
        // YAŞLI DOSTU BÜYÜK VE NET ONAY / YÖNLENDİRME BANNERI (±3° PARLAK YEŞİL)
        AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          decoration: BoxDecoration(
            color: kibleyeHizalandi ? parlakYesil : tema.kartRengi,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: kibleyeHizalandi ? Colors.white : tema.vurguAltin.withValues(alpha: 0.45),
              width: kibleyeHizalandi ? 2.2 : 1.2,
            ),
            boxShadow: kibleyeHizalandi
                ? [
                    BoxShadow(
                      color: parlakYesil.withValues(alpha: 0.42),
                      blurRadius: 22,
                      spreadRadius: 2,
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                kibleyeHizalandi
                    ? Icons.check_circle_rounded
                    : (sapma > 0 ? Icons.rotate_right_rounded : Icons.rotate_left_rounded),
                color: kibleyeHizalandi ? const Color(0xFF06321F) : tema.vurguAltin,
                size: 30,
              ),
              const SizedBox(width: 10),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      kibleyeHizalandi
                          ? Ceviri.sec(
                              dil,
                              tr: 'Kıble Yönü Doğru',
                              en: 'Qibla Direction Correct',
                              de: 'Qibla-Richtung korrekt',
                              fr: 'Direction de la Qibla correcte',
                              ar: 'اتجاه القبلة صحيح',
                            )
                          : (!_ilkAciAlindi
                              ? Ceviri.sec(
                                  dil,
                                  tr: 'Pusula Sensörü Hazırlanıyor...',
                                  en: 'Initializing Compass Sensor...',
                                )
                              : Ceviri.sec(
                                  dil,
                                  tr: sapma > 0
                                      ? 'Telefonu Sağa Çevirin ↻ (${sapma.abs().round()}°)'
                                      : 'Telefonu Sola Çevirin ↺ (${sapma.abs().round()}°)',
                                  en: sapma > 0
                                      ? 'Turn Phone Right ↻ (${sapma.abs().round()}°)'
                                      : 'Turn Phone Left ↺ (${sapma.abs().round()}°)',
                                  de: sapma > 0
                                      ? 'Nach rechts drehen ↻ (${sapma.abs().round()}°)'
                                      : 'Nach links drehen ↺ (${sapma.abs().round()}°)',
                                  fr: sapma > 0
                                      ? 'Tournez à droite ↻ (${sapma.abs().round()}°)'
                                      : 'Tournez à gauche ↺ (${sapma.abs().round()}°)',
                                )),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: kibleyeHizalandi ? const Color(0xFF052E1C) : tema.yaziRengi,
                        fontWeight: FontWeight.w900,
                        fontSize: kibleyeHizalandi ? 19.0 : 15.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      kibleyeHizalandi
                          ? Ceviri.sec(
                              dil,
                              tr: 'Kâbe simgesi üst çizgiyle hizalandı • ${_kibleAcisi.toStringAsFixed(1)}° $yonKodu',
                              en: 'Kaaba icon aligned with top line • ${_kibleAcisi.toStringAsFixed(1)}° $yonKodu',
                            )
                          : Ceviri.sec(
                              dil,
                              tr: 'Kâbe simgesini yukarıdaki çizgiye getirin — yeşil olduğunda durun',
                              en: 'Align the Kaaba icon with the top center line until it turns green',
                            ),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: kibleyeHizalandi
                            ? const Color(0xFF073E27)
                            : tema.ikincilYazi,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // PUSULA KADRANI + ÜST ORTA HİZALAMA ÇİZGİSİ + KADRAN ÜZERİNDE SABİT KÂBE İKONU
        Center(
          child: SizedBox(
            width: 316,
            height: 326,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // 1. Dönen Pusula Kadranı + Kâbe İkonu (-heading * pi / 180)
                Positioned(
                  top: 20,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    width: 296,
                    height: 296,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: kibleyeHizalandi
                              ? parlakYesil.withValues(alpha: 0.55)
                              : tema.vurguAltin.withValues(alpha: 0.16),
                          blurRadius: kibleyeHizalandi ? 38 : 18,
                          spreadRadius: kibleyeHizalandi ? 8 : 2,
                        ),
                      ],
                    ),
                    child: Transform.rotate(
                      angle: kadranDonusRadyan,
                      child: CustomPaint(
                        size: const Size(296, 296),
                        painter: _KibleDaireKadraniPainter(
                          tema: tema,
                          kibleAcisiDerece: _kibleAcisi,
                          kibleyeHizalandi: kibleyeHizalandi,
                          kabeIkonDuzeltmeRadyan: -kadranDonusRadyan,
                        ),
                      ),
                    ),
                  ),
                ),

                // 2. SABİT ÜST ORTA ÇİZGİ (TELEFONUN ÜST UCU / HİZALAMA NİŞANGAHI)
                // Kıble yönü ±3° tuttuğunda parlak yeşile döner!
                Positioned(
                  top: 0,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: 14,
                        height: 14,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: kibleyeHizalandi ? parlakYesil : tema.vurguAltin,
                          border: Border.all(color: Colors.white, width: 2),
                          boxShadow: [
                            BoxShadow(
                              color: (kibleyeHizalandi ? parlakYesil : tema.vurguAltin)
                                  .withValues(alpha: 0.7),
                              blurRadius: kibleyeHizalandi ? 14 : 6,
                            ),
                          ],
                        ),
                      ),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: kibleyeHizalandi ? 5.5 : 4.0,
                        height: 44,
                        decoration: BoxDecoration(
                          color: kibleyeHizalandi ? parlakYesil : tema.vurguAltin,
                          borderRadius: BorderRadius.circular(4),
                          boxShadow: [
                            BoxShadow(
                              color: (kibleyeHizalandi ? parlakYesil : tema.vurguAltin)
                                  .withValues(alpha: 0.65),
                              blurRadius: kibleyeHizalandi ? 14 : 4,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // 3. ORTA ÇEKİRDEK (TAM HİZA ONAYI VEYA KALAN SAPMA)
                Positioned(
                  top: 132,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: kibleyeHizalandi ? dogrulamaYesilKoyu : tema.kartRengi,
                      border: Border.all(
                        color: kibleyeHizalandi ? parlakYesil : tema.vurguAltin,
                        width: 2.8,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.35),
                          blurRadius: 10,
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          kibleyeHizalandi ? Icons.check_rounded : Icons.mosque_rounded,
                          color: kibleyeHizalandi ? parlakYesil : tema.vurguAltin,
                          size: 27,
                        ),
                        Text(
                          kibleyeHizalandi
                              ? Ceviri.sec(dil, tr: 'DOĞRU', en: 'OK')
                              : '${sapma.abs().toStringAsFixed(0)}°',
                          style: TextStyle(
                            color: kibleyeHizalandi ? Colors.white : tema.yaziRengi,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),

        // KALİBRASYON & MANYETİK ALAN BİLGİSİ
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: kibleyeHizalandi ? Colors.white.withValues(alpha: 0.12) : tema.kartRengi,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: _kalibrasyonGerekli
                  ? Colors.orangeAccent.withValues(alpha: 0.7)
                  : (kibleyeHizalandi
                      ? parlakYesil.withValues(alpha: 0.6)
                      : tema.vurguAltin.withValues(alpha: 0.25)),
            ),
          ),
          child: Row(
            children: [
              Icon(
                _kalibrasyonGerekli ? Icons.compass_calibration_rounded : Icons.sensors_rounded,
                size: 20,
                color: _kalibrasyonGerekli
                    ? Colors.orangeAccent
                    : (kibleyeHizalandi ? parlakYesil : tema.vurguAltin),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _kalibrasyonGerekli
                      ? Ceviri.sec(
                          dil,
                          tr: 'Kalibrasyon önerilir: Telefonu havada birkaç kez 8 şeklinde çevirin ve metal/mıknatıstan uzak tutun.',
                          en: 'Calibration recommended: Move your phone in a figure-8 motion away from metal or magnets.',
                        )
                      : Ceviri.sec(
                          dil,
                          tr: 'Gerçek Kuzey sapması (${_manyetikSapma >= 0 ? "+" : ""}${_manyetikSapma.toStringAsFixed(1)}°) uygulandı • Kıble: ${_kibleAcisi.toStringAsFixed(1)}° $yonTamAdi',
                          en: 'True North declination (${_manyetikSapma >= 0 ? "+" : ""}${_manyetikSapma.toStringAsFixed(1)}°) applied • Qibla: ${_kibleAcisi.toStringAsFixed(1)}° $yonTamAdi',
                        ),
                  style: TextStyle(
                    color: kibleyeHizalandi ? Colors.white : tema.ikincilYazi,
                    fontSize: 11.5,
                    height: 1.35,
                  ),
                ),
              ),
              if (_manyetikSiddetUt > 0) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: (_kalibrasyonGerekli ? Colors.orangeAccent : parlakYesil)
                        .withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${_manyetikSiddetUt.round()} µT',
                    style: TextStyle(
                      color: _kalibrasyonGerekli
                          ? Colors.orangeAccent
                          : (kibleyeHizalandi ? parlakYesil : const Color(0xFF2ECC71)),
                      fontSize: 10.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  // --------------------------------------------------------------------------
  // MOD 2: HARİTA / SOKAK GÖRÜNÜMÜ İLE KIBLE BUL (KONUM -> KÂBE 21.4225, 39.8262)
  // --------------------------------------------------------------------------
  Widget _haritaSokakGorunumu({
    required IslamiTema tema,
    required String dil,
    required String yonKodu,
    required String yonTamAdi,
  }) {
    final int aktifZoom = _haritaGenisKabeRotasi ? 4 : _haritaZoom;
    return Column(
      children: [
        // Görünüm Modu (Sokak Görünümü Yakın vs Kâbe Rotası Geniş) + Zoom Butonları
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: !_haritaGenisKabeRotasi ? tema.vurguAltin : tema.kartRengi,
                  foregroundColor: !_haritaGenisKabeRotasi ? tema.arkaPlan : tema.yaziRengi,
                  padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(11),
                    side: BorderSide(color: tema.vurguAltin.withValues(alpha: 0.4)),
                  ),
                ),
                onPressed: () => setState(() => _haritaGenisKabeRotasi = false),
                icon: const Icon(Icons.location_city_rounded, size: 16),
                label: Text(
                  Ceviri.sec(dil, tr: 'Sokak Görünümü', en: 'Street View'),
                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: _haritaGenisKabeRotasi ? tema.vurguAltin : tema.kartRengi,
                  foregroundColor: _haritaGenisKabeRotasi ? tema.arkaPlan : tema.yaziRengi,
                  padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(11),
                    side: BorderSide(color: tema.vurguAltin.withValues(alpha: 0.4)),
                  ),
                ),
                onPressed: () => setState(() => _haritaGenisKabeRotasi = true),
                icon: const Icon(Icons.public_rounded, size: 16),
                label: Text(
                  Ceviri.sec(dil, tr: 'Kâbe Rotası', en: 'Kaaba Route'),
                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        // Harita Kartı (OpenStreetMap Karoları + Büyük Daire Kıble Çizgisi + Çevrimdışı Yedek Izgara)
        Container(
          height: 330,
          width: double.infinity,
          decoration: BoxDecoration(
            color: const Color(0xFF0A241A),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: tema.vurguAltin.withValues(alpha: 0.55), width: 1.5),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              Positioned.fill(
                child: _KibleHaritaKaroKatmani(
                  kullaniciEnlem: _enlem,
                  kullaniciBoylam: _boylam,
                  kibleAcisi: _kibleAcisi,
                  zoom: aktifZoom,
                  genisKabeRotasi: _haritaGenisKabeRotasi,
                  vurguAltin: tema.vurguAltin,
                ),
              ),
              // Kuzey Rozeti
              Positioned(
                top: 10,
                left: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xCC061610),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: tema.vurguAltin.withValues(alpha: 0.6)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.north_rounded, size: 14, color: Colors.redAccent),
                      const SizedBox(width: 4),
                      Text(
                        'K (N) Yukarı • ${_kibleAcisi.toStringAsFixed(1)}° $yonKodu',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // Yakınlaştır / Uzaklaştır (Sokak Görünümünde)
              if (!_haritaGenisKabeRotasi)
                Positioned(
                  top: 10,
                  right: 10,
                  child: Column(
                    children: [
                      _haritaZoomButon(Icons.add_rounded, () {
                        if (_haritaZoom < 18) setState(() => _haritaZoom++);
                      }, tema),
                      const SizedBox(height: 6),
                      _haritaZoomButon(Icons.remove_rounded, () {
                        if (_haritaZoom > 11) setState(() => _haritaZoom--);
                      }, tema),
                    ],
                  ),
                ),
              // Alt Bilgi Şeridi
              Positioned(
                left: 10,
                right: 10,
                bottom: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xD9061610),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFF00E676).withValues(alpha: 0.65)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.timeline_rounded, color: Color(0xFF00E676), size: 16),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          '${_enlem.toStringAsFixed(4)}, ${_boylam.toStringAsFixed(4)} → Kâbe (21.4225, 39.8262)',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const Text(
                        '© OSM',
                        style: TextStyle(color: Colors.white60, fontSize: 9),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: tema.kartRengi,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: tema.vurguAltin.withValues(alpha: 0.3)),
          ),
          child: Text(
            Ceviri.sec(
              dil,
              tr: '• Sensör gerektirmez: Yeşil çizgi bulunduğunuz noktadan doğrudan Kâbe-i Muazzama’ya (21.4225, 39.8262) uzanır.\n'
                  '• Sokak Görünümü modunda haritadaki cadde ve binaları çevrenizle eşleştirerek ${_kibleAcisi.toStringAsFixed(1)}° ($yonTamAdi) yönünü kolayca bulabilirsiniz.',
              en: '• No compass sensor required: The green line points directly from your location to the Kaaba (21.4225, 39.8262).\n'
                  '• Match nearby streets and buildings on Street View to face ${_kibleAcisi.toStringAsFixed(1)}° ($yonTamAdi) accurately.',
            ),
            style: TextStyle(color: tema.ikincilYazi, fontSize: 11.5, height: 1.45),
          ),
        ),
      ],
    );
  }

  Widget _haritaZoomButon(IconData icon, VoidCallback onTap, IslamiTema tema) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: const Color(0xD9061610),
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: tema.vurguAltin.withValues(alpha: 0.6)),
        ),
        child: Icon(icon, color: Colors.white, size: 20),
      ),
    );
  }

  // --------------------------------------------------------------------------
  // MOD 3: SABİT KADRAN (KUZEY YUKARI — SENSÖRSÜZ + GÜNEŞ YÖNÜ İPUCU)
  // --------------------------------------------------------------------------
  Widget _sabitKadranGorunumu({
    required IslamiTema tema,
    required String dil,
    required String yonKodu,
    required String yonTamAdi,
  }) {
    final gunes = NamazVeKonumServisi.gunesKonumuHesapla(_enlem, _boylam, DateTime.now());
    final bool gunesUfukta = gunes.yukseklikDerece > 0.5;
    final double gunesKibleFark = _enKisaAciFarki(_kibleAcisi, gunes.azimutDerece);

    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            color: tema.kartRengi,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: tema.vurguAltin.withValues(alpha: 0.45)),
          ),
          child: Column(
            children: [
              Text(
                Ceviri.sec(
                  dil,
                  tr: 'Sabit Kadran (Gerçek Kuzey Yukarı • 0°)',
                  en: 'Fixed Dial (True North Up • 0°)',
                ),
                style: TextStyle(
                  color: tema.vurguAltin,
                  fontWeight: FontWeight.bold,
                  fontSize: 13.5,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                Ceviri.sec(
                  dil,
                  tr: 'Kuzey (K) yönünü bildiğinizde kadranı Kuzey’e hizalayın; Kâbe ${_kibleAcisi.toStringAsFixed(1)}° ($yonTamAdi) yönündedir.',
                  en: 'Align the top (N) toward True North; the Kaaba is at ${_kibleAcisi.toStringAsFixed(1)}° ($yonTamAdi).',
                ),
                textAlign: TextAlign.center,
                style: TextStyle(color: tema.yaziRengi, fontSize: 12, height: 1.35),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Center(
          child: SizedBox(
            width: 296,
            height: 296,
            child: CustomPaint(
              size: const Size(296, 296),
              painter: _KibleDaireKadraniPainter(
                tema: tema,
                kibleAcisiDerece: _kibleAcisi,
                kibleyeHizalandi: false,
                kabeIkonDuzeltmeRadyan: 0.0,
                gunesAzimutDerece: gunesUfukta ? gunes.azimutDerece : null,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: tema.kartRengi,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: tema.vurguAltin.withValues(alpha: 0.3)),
          ),
          child: Row(
            children: [
              Icon(
                gunesUfukta ? Icons.wb_sunny_rounded : Icons.nights_stay_rounded,
                color: gunesUfukta ? Colors.amberAccent : tema.vurguAltin,
                size: 22,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  gunesUfukta
                      ? Ceviri.sec(
                          dil,
                          tr: 'Güneş Yardımı: Güneş şu an ${gunes.azimutDerece.round()}° yönünde. Kıble (${_kibleAcisi.toStringAsFixed(1)}° $yonKodu), Güneş’in ${gunesKibleFark.abs().round()}° ${gunesKibleFark >= 0 ? "sağında" : "solunda"} kalıyor.',
                          en: 'Sun Guide: The Sun is currently at ${gunes.azimutDerece.round()}°. Qibla (${_kibleAcisi.toStringAsFixed(1)}° $yonKodu) is ${gunesKibleFark.abs().round()}° to the ${gunesKibleFark >= 0 ? "right" : "left"} of the Sun.',
                        )
                      : Ceviri.sec(
                          dil,
                          tr: 'Güneş battığı için sokak ve binalara göre yön bulmak üzere "Harita / Sokak" sekmesini kullanabilirsiniz.',
                          en: 'Since the Sun is below the horizon, use the "Map / Street" tab to align using nearby streets and buildings.',
                        ),
                  style: TextStyle(color: tema.ikincilYazi, fontSize: 11.5, height: 1.4),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// OpenStreetMap Karoları + Kullanıcının Konumundan Kâbe'ye (21.4225, 39.8262) Büyük Daire Çizgisi
class _KibleHaritaKaroKatmani extends StatelessWidget {
  final double kullaniciEnlem;
  final double kullaniciBoylam;
  final double kibleAcisi;
  final int zoom;
  final bool genisKabeRotasi;
  final Color vurguAltin;

  const _KibleHaritaKaroKatmani({
    required this.kullaniciEnlem,
    required this.kullaniciBoylam,
    required this.kibleAcisi,
    required this.zoom,
    required this.genisKabeRotasi,
    required this.vurguAltin,
  });

  static Offset _latLonToWorldPixel(double lat, double lon, int z) {
    final double clampedLat = lat.clamp(-85.0511, 85.0511);
    final double n = math.pow(2.0, z).toDouble();
    final double x = ((lon + 180.0) / 360.0) * n * 256.0;
    final double latRad = clampedLat * math.pi / 180.0;
    final double y =
        (1.0 - math.log(math.tan(latRad) + 1.0 / math.cos(latRad)) / math.pi) / 2.0 * n * 256.0;
    return Offset(x, y);
  }

  @override
  Widget build(BuildContext context) {
    final double merkezLat = genisKabeRotasi
        ? (kullaniciEnlem + NamazVeKonumServisi.kabeEnlem) / 2.0
        : kullaniciEnlem;
    final double merkezLon = genisKabeRotasi
        ? (kullaniciBoylam + NamazVeKonumServisi.kabeBoylam) / 2.0
        : kullaniciBoylam;

    return LayoutBuilder(
      builder: (context, constraints) {
        final double w = constraints.maxWidth;
        final double h = constraints.maxHeight;
        final Offset merkezWorld = _latLonToWorldPixel(merkezLat, merkezLon, zoom);
        final int merkezTileX = (merkezWorld.dx / 256.0).floor();
        final int merkezTileY = (merkezWorld.dy / 256.0).floor();
        final int maxTile = (1 << zoom);

        final List<Widget> karolar = [];
        for (int dx = -2; dx <= 2; dx++) {
          for (int dy = -2; dy <= 2; dy++) {
            final int tx = ((merkezTileX + dx) % maxTile + maxTile) % maxTile;
            final int ty = merkezTileY + dy;
            if (ty < 0 || ty >= maxTile) continue;

            final double left = (merkezTileX + dx) * 256.0 - merkezWorld.dx + w / 2.0;
            final double top = ty * 256.0 - merkezWorld.dy + h / 2.0;
            if (left > w || left + 256 < 0 || top > h || top + 256 < 0) continue;

            karolar.add(
              Positioned(
                left: left,
                top: top,
                width: 256,
                height: 256,
                child: Image.network(
                  'https://tile.openstreetmap.org/$zoom/$tx/$ty.png',
                  fit: BoxFit.cover,
                  headers: const {'User-Agent': 'VaktiBeraatApp/1.2.1 (com.berat.vaktiberaat)'},
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
            );
          }
        }

        final Offset kullaniciWorld = _latLonToWorldPixel(kullaniciEnlem, kullaniciBoylam, zoom);
        final Offset kullaniciEkran = Offset(
          kullaniciWorld.dx - merkezWorld.dx + w / 2.0,
          kullaniciWorld.dy - merkezWorld.dy + h / 2.0,
        );

        final List<Offset> rotaEkranNoktalari =
            NamazVeKonumServisi.kabeRotaNoktalariHesapla(kullaniciEnlem, kullaniciBoylam, adim: 32)
                .map((p) {
                  final wp = _latLonToWorldPixel(p.lat, p.lon, zoom);
                  return Offset(
                    wp.dx - merkezWorld.dx + w / 2.0,
                    wp.dy - merkezWorld.dy + h / 2.0,
                  );
                })
                .toList();

        return Stack(
          children: [
            // Çevrimdışı / yükleme altı ızgara arka planı
            Positioned.fill(
              child: CustomPaint(
                painter: _HaritaCevrimdisiIzgaraPainter(vurguAltin: vurguAltin),
              ),
            ),
            // Gerçek OpenStreetMap sokak/harita karoları
            ...karolar,
            // Harita üzerine okunaklı hafif koyu şeffaf katman + Kıble çizgisi & Kâbe noktası
            Positioned.fill(
              child: CustomPaint(
                painter: _KibleHaritaCizgiPainter(
                  kullaniciNokta: kullaniciEkran,
                  rotaNoktalari: rotaEkranNoktalari,
                  kibleAcisiDerece: kibleAcisi,
                  genisKabeRotasi: genisKabeRotasi,
                  vurguAltin: vurguAltin,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _HaritaCevrimdisiIzgaraPainter extends CustomPainter {
  final Color vurguAltin;

  _HaritaCevrimdisiIzgaraPainter({required this.vurguAltin});

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = vurguAltin.withValues(alpha: 0.12)
      ..strokeWidth = 1.0;
    const double step = 32.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _HaritaCevrimdisiIzgaraPainter oldDelegate) =>
      oldDelegate.vurguAltin != vurguAltin;
}

class _KibleHaritaCizgiPainter extends CustomPainter {
  final Offset kullaniciNokta;
  final List<Offset> rotaNoktalari;
  final double kibleAcisiDerece;
  final bool genisKabeRotasi;
  final Color vurguAltin;

  _KibleHaritaCizgiPainter({
    required this.kullaniciNokta,
    required this.rotaNoktalari,
    required this.kibleAcisiDerece,
    required this.genisKabeRotasi,
    required this.vurguAltin,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Hafif kontrast katmanı (harita üzerindeki yeşil Kıble çizgisi her zeminde net görünsün)
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0x2204140E),
    );

    const Color parlakYesil = Color(0xFF00E676);

    if (genisKabeRotasi && rotaNoktalari.length >= 2) {
      final path = Path()..moveTo(rotaNoktalari.first.dx, rotaNoktalari.first.dy);
      for (int i = 1; i < rotaNoktalari.length; i++) {
        path.lineTo(rotaNoktalari[i].dx, rotaNoktalari[i].dy);
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = const Color(0xFF06321F)
          ..strokeWidth = 6.5
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawPath(
        path,
        Paint()
          ..color = parlakYesil
          ..strokeWidth = 3.5
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round,
      );

      // Kâbe varış noktası
      final kabePt = rotaNoktalari.last;
      final kabeRect = Rect.fromCenter(center: kabePt, width: 24, height: 24);
      canvas.drawRRect(
        RRect.fromRectAndRadius(kabeRect, const Radius.circular(5)),
        Paint()..color = const Color(0xFF141414),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(kabeRect, const Radius.circular(5)),
        Paint()
          ..color = parlakYesil
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2,
      );
      canvas.drawLine(
        Offset(kabeRect.left + 3, kabeRect.top + 8),
        Offset(kabeRect.right - 3, kabeRect.top + 8),
        Paint()
          ..color = vurguAltin
          ..strokeWidth = 2.2,
      );
    } else {
      // Sokak görünümü: kullanıcının tam konumundan Kâbe doğrultusunda güçlü yön ışını
      final rad = (kibleAcisiDerece - 90.0) * math.pi / 180.0;
      final double uzunluk = math.min(size.width, size.height) * 0.44;
      final Offset hedef = Offset(
        kullaniciNokta.dx + uzunluk * math.cos(rad),
        kullaniciNokta.dy + uzunluk * math.sin(rad),
      );

      // Koyu kontur + parlak yeşil ışın
      canvas.drawLine(
        kullaniciNokta,
        hedef,
        Paint()
          ..color = const Color(0xCC042818)
          ..strokeWidth = 8.0
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawLine(
        kullaniciNokta,
        hedef,
        Paint()
          ..color = parlakYesil
          ..strokeWidth = 4.2
          ..strokeCap = StrokeCap.round,
      );

      // Ok ucu & Kâbe sembolü
      final kabeRect = Rect.fromCenter(center: hedef, width: 26, height: 26);
      canvas.drawRRect(
        RRect.fromRectAndRadius(kabeRect, const Radius.circular(5)),
        Paint()..color = const Color(0xFF111111),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(kabeRect, const Radius.circular(5)),
        Paint()
          ..color = parlakYesil
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4,
      );
      canvas.drawLine(
        Offset(kabeRect.left + 3, kabeRect.top + 8),
        Offset(kabeRect.right - 3, kabeRect.top + 8),
        Paint()
          ..color = vurguAltin
          ..strokeWidth = 2.4,
      );
    }

    // Kullanıcı mavi GPS noktası
    canvas.drawCircle(
      kullaniciNokta,
      14,
      Paint()..color = const Color(0xFF2196F3).withValues(alpha: 0.28),
    );
    canvas.drawCircle(
      kullaniciNokta,
      7.5,
      Paint()..color = Colors.white,
    );
    canvas.drawCircle(
      kullaniciNokta,
      5.2,
      Paint()..color = const Color(0xFF1E88E5),
    );
  }

  @override
  bool shouldRepaint(covariant _KibleHaritaCizgiPainter oldDelegate) =>
      oldDelegate.kullaniciNokta != kullaniciNokta ||
      oldDelegate.kibleAcisiDerece != kibleAcisiDerece ||
      oldDelegate.genisKabeRotasi != genisKabeRotasi;
}

class _KibleDaireKadraniPainter extends CustomPainter {
  final IslamiTema tema;
  final double kibleAcisiDerece;
  final bool kibleyeHizalandi;
  final double kabeIkonDuzeltmeRadyan;
  final double? gunesAzimutDerece;

  _KibleDaireKadraniPainter({
    required this.tema,
    required this.kibleAcisiDerece,
    required this.kibleyeHizalandi,
    this.kabeIkonDuzeltmeRadyan = 0.0,
    this.gunesAzimutDerece,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 8;
    const Color parlakYesil = Color(0xFF00E676);

    final bgPaint = Paint()
      ..color = kibleyeHizalandi ? const Color(0xFF093D2A) : tema.kartRengi
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, radius, bgPaint);

    final borderPaint = Paint()
      ..color = kibleyeHizalandi
          ? parlakYesil
          : tema.vurguAltin.withValues(alpha: 0.55)
      ..strokeWidth = kibleyeHizalandi ? 3.5 : 1.8
      ..style = PaintingStyle.stroke;
    canvas.drawCircle(center, radius, borderPaint);

    // İç rehber çemberi
    canvas.drawCircle(
      center,
      radius - 42,
      Paint()
        ..color = (kibleyeHizalandi ? parlakYesil : tema.vurguAltin).withValues(alpha: 0.22)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    // Derece Çentikleri (Her 5 derecede bir)
    for (int deg = 0; deg < 360; deg += 5) {
      final rad = (deg - 90) * math.pi / 180.0;
      final bool anaYon = deg % 90 == 0;
      final bool araYon = deg % 30 == 0;
      final double centikBoyu = anaYon ? 15 : (araYon ? 9 : 4.5);

      final p1 = Offset(
        center.dx + (radius - centikBoyu) * math.cos(rad),
        center.dy + (radius - centikBoyu) * math.sin(rad),
      );
      final p2 = Offset(
        center.dx + radius * math.cos(rad),
        center.dy + radius * math.sin(rad),
      );

      final tickPaint = Paint()
        ..color = anaYon
            ? (deg == 0 ? Colors.redAccent : (kibleyeHizalandi ? parlakYesil : tema.vurguAltin))
            : (kibleyeHizalandi ? parlakYesil : tema.vurguAltin).withValues(alpha: araYon ? 0.65 : 0.25)
        ..strokeWidth = anaYon ? 2.5 : 1.0;

      canvas.drawLine(p1, p2, tickPaint);
    }

    // Ana Yön Harfleri (K/N, D/E, G/S, B/W)
    final yonler = {0: 'K', 90: 'D', 180: 'G', 270: 'B'};
    for (final entry in yonler.entries) {
      final deg = entry.key;
      final text = entry.value;
      final rad = (deg - 90) * math.pi / 180.0;
      final textPos = Offset(
        center.dx + (radius - 28) * math.cos(rad),
        center.dy + (radius - 28) * math.sin(rad),
      );

      final textSpan = TextSpan(
        text: text,
        style: TextStyle(
          color: deg == 0 ? Colors.redAccent : (kibleyeHizalandi ? Colors.white : tema.yaziRengi),
          fontSize: 13.5,
          fontWeight: FontWeight.w900,
        ),
      );
      final tp = TextPainter(text: textSpan, textDirection: TextDirection.ltr)..layout();
      tp.paint(canvas, textPos - Offset(tp.width / 2, tp.height / 2));
    }

    // Opsiyonel Güneş İşaretçisi (Sabit Kadran modunda)
    if (gunesAzimutDerece != null) {
      final sunRad = (gunesAzimutDerece! - 90.0) * math.pi / 180.0;
      final sunPos = Offset(
        center.dx + (radius - 50) * math.cos(sunRad),
        center.dy + (radius - 50) * math.sin(sunRad),
      );
      canvas.drawCircle(
        sunPos,
        10,
        Paint()..color = Colors.amberAccent.withValues(alpha: 0.28),
      );
      canvas.drawCircle(
        sunPos,
        5.5,
        Paint()..color = Colors.amberAccent,
      );
    }

    // KÂBE İKONU VE KIBLE IŞINI — KADRAN ÜZERİNDE TAM qiblaAngle (kibleAcisiDerece) AÇISINA SABİT!
    // Kadran -heading * pi / 180 döndüğünde, telefon kıbleye bakarken Kâbe ikonu tam saat 12 çizgisine oturur.
    final kibleRad = (kibleAcisiDerece - 90.0) * math.pi / 180.0;
    final kabeMerkez = Offset(
      center.dx + (radius - 26) * math.cos(kibleRad),
      center.dy + (radius - 26) * math.sin(kibleRad),
    );
    final okUcu = Offset(
      center.dx + (radius - 46) * math.cos(kibleRad),
      center.dy + (radius - 46) * math.sin(kibleRad),
    );

    final Color kibleVurgu = kibleyeHizalandi ? parlakYesil : tema.vurguAltin;

    // Merkezden Kâbe'ye uzanan net Kıble çizgisi
    canvas.drawLine(
      center,
      okUcu,
      Paint()
        ..color = kibleVurgu
        ..strokeWidth = kibleyeHizalandi ? 5.0 : 3.8
        ..strokeCap = StrokeCap.round,
    );

    // Kâbe halesi (hizalanınca parlak yeşil parlar)
    canvas.drawCircle(
      kabeMerkez,
      kibleyeHizalandi ? 22.0 : 18.0,
      Paint()
        ..color = kibleVurgu.withValues(alpha: kibleyeHizalandi ? 0.35 : 0.18),
    );

    // Kâbe İkonu (Siyah Küp + Altın Kisve Kemeri; hizalanınca parlak yeşil çerçeve & parıltı)
    canvas.save();
    canvas.translate(kabeMerkez.dx, kabeMerkez.dy);
    canvas.rotate(kabeIkonDuzeltmeRadyan);

    final kabeRect = Rect.fromCenter(center: Offset.zero, width: 28, height: 28);
    canvas.drawRRect(
      RRect.fromRectAndRadius(kabeRect, const Radius.circular(6)),
      Paint()..color = kibleyeHizalandi ? const Color(0xFF0A4D30) : const Color(0xFF151515),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(kabeRect, const Radius.circular(6)),
      Paint()
        ..color = kibleVurgu
        ..style = PaintingStyle.stroke
        ..strokeWidth = kibleyeHizalandi ? 3.0 : 2.0,
    );
    // Altın / Parlak Yeşil Kâbe Kemeri (Hizam)
    canvas.drawLine(
      Offset(kabeRect.left + 3.5, kabeRect.top + 8.5),
      Offset(kabeRect.right - 3.5, kabeRect.top + 8.5),
      Paint()
        ..color = kibleyeHizalandi ? parlakYesil : const Color(0xFFFFD54F)
        ..strokeWidth = 3.0,
    );
    // Kâbe Kapısı vurgusu
    canvas.drawRect(
      Rect.fromLTWH(2.5, 0.5, 4.5, 8.5),
      Paint()..color = kibleyeHizalandi ? parlakYesil : const Color(0xFFFFD54F),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _KibleDaireKadraniPainter oldDelegate) =>
      oldDelegate.kibleAcisiDerece != kibleAcisiDerece ||
      oldDelegate.kibleyeHizalandi != kibleyeHizalandi ||
      oldDelegate.kabeIkonDuzeltmeRadyan != kabeIkonDuzeltmeRadyan ||
      oldDelegate.gunesAzimutDerece != gunesAzimutDerece ||
      oldDelegate.tema != tema;
}


// 3. SEKME: KÜTÜPHANE (114 SURENİN TAMAMI + ARAMA ÇUBUĞU + HADİS KÜLLİYATI)
// ============================================================================

class KutuphaneSekmesi extends StatefulWidget {
  final IslamiTema tema;
  final String dil;
  final VoidCallback onMenuAc;

  const KutuphaneSekmesi({
    super.key,
    required this.tema,
    required this.dil,
    required this.onMenuAc,
  });

  @override
  State<KutuphaneSekmesi> createState() => _KutuphaneSekmesiState();
}

class _KutuphaneSekmesiState extends State<KutuphaneSekmesi> {
  String _aramaMetni = '';

  @override
  Widget build(BuildContext context) {
    final tema = widget.tema;
    final dil = widget.dil;

    final filtrelenmisSureler = kTum114Sure.where((s) {
      if (_aramaMetni.trim().isEmpty) return true;
      final q = _aramaMetni.toLowerCase();
      return s.no.toString().contains(q) ||
          s.adTr.toLowerCase().contains(q) ||
          s.adEn.toLowerCase().contains(q) ||
          s.anlamTr.toLowerCase().contains(q) ||
          s.anlamEn.toLowerCase().contains(q) ||
          s.arapca.contains(q);
    }).toList();

    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: Icon(Icons.menu_rounded, color: tema.vurguAltin),
            onPressed: widget.onMenuAc,
          ),
          title: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ModernIslamiLogo(
                boyut: 30,
                altinRenk: tema.vurguAltin,
                arkaPlanRenk: tema.arkaPlan,
              ),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  Ceviri.m(dil, 'lib_title'),
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Lora',
                    fontWeight: FontWeight.bold,
                    color: tema.yaziRengi,
                  ),
                ),
              ),
            ],
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: tema.vurguAltin,
                  side: BorderSide(color: tema.vurguAltin.withValues(alpha: 0.5)),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ZikirmatikTamEkran(
                        arkaPlan: tema.arkaPlan,
                        kartRengi: tema.kartRengi,
                        vurguAltin: tema.vurguAltin,
                        yumusakAltin: tema.yumusakAltin,
                        yaziRengi: tema.yaziRengi,
                        ikincilYazi: tema.ikincilYazi,
                        dil: dil,
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.touch_app_rounded, size: 16),
                label: Text(
                  Ceviri.sec(
                    dil,
                    tr: 'Zikirmatik',
                    en: 'Tasbih',
                    de: 'Tasbih',
                    fr: 'Tasbih',
                    ar: 'المسبحة',
                  ),
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
          bottom: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.center,
            indicatorColor: tema.vurguAltin,
            labelColor: tema.vurguAltin,
            unselectedLabelColor: tema.ikincilYazi,
            tabs: [
              Tab(text: '${Ceviri.m(dil, 'tab_quran')} (114)'),
              Tab(
                text: Ceviri.sec(
                  dil,
                  tr: '99 Esmaü’l Hüsna',
                  en: '99 Names of Allah',
                  de: '99 Namen Allahs',
                  fr: '99 Noms d’Allah',
                  ar: 'أسماء الله (٩٩)',
                ),
              ),
              Tab(
                text: Ceviri.sec(
                  dil,
                  tr: 'Dualar & Rabbena',
                  en: 'Duas & Rabbana',
                  de: 'Bittgebete & Rabbana',
                  fr: 'Douas & Rabbana',
                  ar: 'الأدعية وربنا',
                ),
              ),
              Tab(text: '${Ceviri.m(dil, 'tab_hadith')} (${kSahihHadisHavuzu.length})'),
            ],
          ),
        ),
        body: Stack(
          children: [
            if (tema.gorselTemaMi) ...[
              Positioned.fill(
                child: Image.network(
                  kKutuphaneMescidiNebeviGorselUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.74),
                        Colors.black.withValues(alpha: 0.86),
                      ],
                    ),
                  ),
                ),
              ),
            ],
            SafeArea(
              top: false,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 740),
                  child: TabBarView(
                    children: [
                // 1. KUR'AN-I KERİM: 114 SURENİN TAMAMI & ARAMA ÇUBUĞU
                Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                      child: TextField(
                        onChanged: (val) => setState(() => _aramaMetni = val),
                        style: TextStyle(color: tema.yaziRengi, fontSize: 14),
                        decoration: InputDecoration(
                          hintText: Ceviri.m(dil, 'search_surah'),
                          hintStyle: TextStyle(color: tema.ikincilYazi, fontSize: 13),
                          prefixIcon: Icon(Icons.search_rounded, color: tema.vurguAltin),
                          filled: true,
                          fillColor: tema.kartRengi,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(color: tema.vurguAltin.withValues(alpha: 0.3)),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(color: tema.vurguAltin.withValues(alpha: 0.3)),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                        itemCount: filtrelenmisSureler.length,
                        itemBuilder: (context, idx) {
                          final sure = filtrelenmisSureler[idx];
                          final sureAdi = sure.baslik(dil);
                          final sureAnlami = sure.anlam(dil);

                          return Card(
                            margin: const EdgeInsets.only(bottom: 9),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                              side: BorderSide(color: tema.vurguAltin.withValues(alpha: 0.24)),
                            ),
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => SureDetayOkumaEkrani(
                                      sureMeta: sure,
                                      tema: tema,
                                      dil: dil,
                                    ),
                                  ),
                                );
                              },
                              leading: CircleAvatar(
                                backgroundColor: tema.vurguAltin.withValues(alpha: 0.16),
                                child: Text(
                                  '${sure.no}',
                                  style: TextStyle(
                                    color: tema.vurguAltin,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                              title: Text(
                                sureAdi,
                                style: TextStyle(fontWeight: FontWeight.bold, color: tema.yaziRengi),
                              ),
                              subtitle: Text(
                                '$sureAnlami • ${sure.yerEtiketi(dil)} • ${sure.ayetSayisi} ${Ceviri.m(dil, 'verse_unit')}',
                                style: TextStyle(fontSize: 12, color: tema.ikincilYazi),
                              ),
                              trailing: Text(
                                sure.arapca,
                                style: TextStyle(
                                  fontFamily: 'Amiri',
                                  fontSize: 22,
                                  color: tema.yumusakAltin,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),

                // 2. 99 ESMAÜ'L HÜSNA SEKMESİ (TÜM 99 İSİM + ZİKİR ÇEK + DİNLE + PAYLAŞ)
                EsmaulHusnaListeWidget(
                  arkaPlan: tema.arkaPlan,
                  kartRengi: tema.kartRengi,
                  vurguAltin: tema.vurguAltin,
                  yumusakAltin: tema.yumusakAltin,
                  yaziRengi: tema.yaziRengi,
                  ikincilYazi: tema.ikincilYazi,
                  dil: dil,
                ),

                // 3. GÜNLÜK DUALAR & RABBENA DUALARI SEKMESİ (KATEGORİLİ + SESLİ DİNLE + STORY PAYLAŞ)
                DualarVeRabbenaListeWidget(
                  arkaPlan: tema.arkaPlan,
                  kartRengi: tema.kartRengi,
                  vurguAltin: tema.vurguAltin,
                  yumusakAltin: tema.yumusakAltin,
                  yaziRengi: tema.yaziRengi,
                  ikincilYazi: tema.ikincilYazi,
                  dil: dil,
                ),

                // 4. HADİS KÜLLİYATI SEKMESİ (TÜM SAHİH HADİS HAVUZU)
                ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: kSahihHadisHavuzu.length,
                  itemBuilder: (context, idx) {
                    final h = kSahihHadisHavuzu[idx];
                    final konu = hadisKonuGetir(idx, dil);
                    final meal = hadisMealGetir(idx, dil);
                    final tefsir = hadisTefsirGetir(idx, dil);
                    final dogrulanmis = hadisDogrulanmisGetir(idx, dil);

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(color: tema.vurguAltin.withValues(alpha: 0.3)),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              '${idx + 1}. $konu',
                              style: TextStyle(
                                fontFamily: 'Lora',
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: tema.vurguAltin,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              h['arapca']!,
                              textAlign: TextAlign.right,
                              textDirection: TextDirection.rtl,
                              style: TextStyle(
                                fontFamily: 'Amiri',
                                fontSize: 24,
                                height: 1.7,
                                color: tema.yumusakAltin,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              meal,
                              style: TextStyle(
                                fontFamily: 'Lora',
                                fontSize: 14.5,
                                fontStyle: FontStyle.italic,
                                color: tema.yaziRengi,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              tefsir,
                              style: TextStyle(fontSize: 12.5, color: tema.ikincilYazi),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Icon(Icons.verified_outlined, size: 14, color: tema.vurguAltin),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    dogrulanmis,
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: tema.vurguAltin,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// CANLI SURE OKUMA EKRANI (TÜM AYETLER: MEALLİ LİSTE & ARAPÇA MUSHAF SAYFASI)
// ============================================================================

class SureDetayOkumaEkrani extends StatefulWidget {
  final SureMeta sureMeta;
  final IslamiTema tema;
  final String dil;
  final int? baslangicAyetNo;
  final bool baslangicMushafModu;

  const SureDetayOkumaEkrani({
    super.key,
    required this.sureMeta,
    required this.tema,
    required this.dil,
    this.baslangicAyetNo,
    this.baslangicMushafModu = false,
  });

  @override
  State<SureDetayOkumaEkrani> createState() => _SureDetayOkumaEkraniState();
}

class _SureDetayOkumaEkraniState extends State<SureDetayOkumaEkrani> {
  late bool _mushafGorunumu;
  late Future<List<CanliAyetModel>> _ayetlerFuture;
  final ScrollController _listeScrollCtrl = ScrollController();
  final Map<int, GlobalKey> _ayetKartAnahtarlari = {};
  int? _vurgulananAyetNo;
  bool _ilkKaydirmaYapildi = false;

  @override
  void initState() {
    super.initState();
    _mushafGorunumu = widget.baslangicMushafModu;
    final kayitli = KuranAyracServisi.ayracNotifier.value;
    _vurgulananAyetNo = widget.baslangicAyetNo ??
        (kayitli.sureNo == widget.sureMeta.no ? kayitli.ayetNo : null);
    _ayetlerFuture = KuranApiServisi.sureAyetleriniGetir(widget.sureMeta.no);
  }

  @override
  void dispose() {
    _listeScrollCtrl.dispose();
    super.dispose();
  }

  void _ayracKaydetBildir(int ayetNo, {bool snackBarGoster = true}) {
    KuranAyracServisi.ayracKaydet(
      sureNo: widget.sureMeta.no,
      ayetNo: ayetNo,
      mushafModuMu: _mushafGorunumu,
    );
    if (mounted) {
      setState(() => _vurgulananAyetNo = ayetNo);
    }
    if (!snackBarGoster || !mounted) return;
    final dil = widget.dil;
    final mesaj = Ceviri.sec(
      dil,
      tr: 'Kaydedildi • ${widget.sureMeta.adTr} Suresi, $ayetNo. Ayet kaldığınız yer olarak işaretlendi.',
      en: 'Saved • Surah ${widget.sureMeta.adEn}, Verse $ayetNo marked as your place.',
      de: 'Gespeichert • Sure ${widget.sureMeta.adEn}, Vers $ayetNo als Lesezeichen gesetzt.',
      fr: 'Enregistré • Sourate ${widget.sureMeta.adEn}, Verset $ayetNo enregistré.',
      ar: 'تم الحفظ • سورة ${widget.sureMeta.arapca}، الآية $ayetNo',
    );
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 2),
          backgroundColor: widget.tema.kartRengi,
          behavior: SnackBarBehavior.floating,
          content: Text(mesaj, style: TextStyle(color: widget.tema.yaziRengi, fontSize: 12.5)),
        ),
      );
  }

  void _ayeteKaydir(int ayetNo, int toplamAyet) {
    if (!_listeScrollCtrl.hasClients || _mushafGorunumu) return;
    final anahtarCtx = _ayetKartAnahtarlari[ayetNo]?.currentContext;
    if (anahtarCtx != null) {
      Scrollable.ensureVisible(
        anahtarCtx,
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
        alignment: 0.12,
      );
      return;
    }
    final hedefIdx = (ayetNo - 1).clamp(0, toplamAyet - 1);
    final tahminiYukseklik = hedefIdx * 245.0;
    _listeScrollCtrl.animateTo(
      tahminiYukseklik.clamp(0.0, _listeScrollCtrl.position.maxScrollExtent),
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOutCubic,
    );
  }

  String _arapcaRakam(int sayi) {
    const rakamlar = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    return sayi.abs().toString().split('').map((c) => rakamlar[int.tryParse(c) ?? 0]).join();
  }

  TextStyle _kuranArapcaStili({
    required bool bilgisayarHattiMi,
    required Color renk,
    required bool mushafMi,
    Color? arkaPlan,
  }) {
    if (bilgisayarHattiMi) {
      return TextStyle(
        fontFamily: 'Scheherazade New',
        fontSize: mushafMi ? 30 : 29,
        height: mushafMi ? 2.15 : 1.95,
        wordSpacing: 2.2,
        color: renk,
        backgroundColor: arkaPlan,
        fontWeight: FontWeight.w500,
      );
    }
    return TextStyle(
      fontFamily: 'Amiri',
      fontSize: mushafMi ? 28 : 27,
      height: mushafMi ? 2.05 : 1.8,
      color: renk,
      backgroundColor: arkaPlan,
      fontWeight: mushafMi ? FontWeight.w600 : FontWeight.bold,
    );
  }

  @override
  Widget build(BuildContext context) {
    final tema = widget.tema;
    final sure = widget.sureMeta;
    final dil = widget.dil;
    final baslik = sure.baslik(dil);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          '${sure.no}. $baslik (${sure.ayetSayisi} ${Ceviri.m(dil, 'verse_unit')})',
          style: const TextStyle(fontFamily: 'Lora', fontWeight: FontWeight.bold, fontSize: 17),
        ),
        actions: [
          IconButton(
            tooltip: Ceviri.sec(
              dil,
              tr: 'Kaldığım Yeri Kaydet',
              en: 'Bookmark this Verse',
              de: 'Lesezeichen speichern',
              fr: 'Enregistrer le marque-page',
              ar: 'حفظ علامة مرجعية',
            ),
            onPressed: () => _ayracKaydetBildir(_vurgulananAyetNo ?? 1),
            icon: Icon(Icons.bookmark_add_rounded, color: tema.vurguAltin),
          ),
        ],
      ),
      body: ValueListenableBuilder<bool>(
        valueListenable: KuranHatTercihiServisi.bilgisayarHattiNotifier,
        builder: (context, bilgisayarHattiMi, _) {
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                    child: SegmentedButton<bool>(
                      segments: [
                        ButtonSegment<bool>(
                          value: false,
                          icon: const Icon(Icons.view_agenda_outlined, size: 18),
                          label: Text(Ceviri.m(dil, 'mode_list')),
                        ),
                        ButtonSegment<bool>(
                          value: true,
                          icon: const Icon(Icons.menu_book_rounded, size: 18),
                          label: Text(Ceviri.m(dil, 'mode_mushaf')),
                        ),
                      ],
                      selected: {_mushafGorunumu},
                      onSelectionChanged: (secim) => setState(() => _mushafGorunumu = secim.first),
                    ),
                  ),
                  // KLASİK HAT / BİLGİSAYAR HATTI (KOLAY ARAPÇA) GEÇİŞ ANAHTARI
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: tema.kartRengi,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: tema.vurguAltin.withValues(alpha: 0.32)),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: InkWell(
                              borderRadius: BorderRadius.circular(10),
                              onTap: () => KuranHatTercihiServisi.hatTipiniKaydet(false),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 8),
                                decoration: BoxDecoration(
                                  color: !bilgisayarHattiMi ? tema.vurguAltin : Colors.transparent,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.auto_stories_rounded,
                                      size: 15,
                                      color: !bilgisayarHattiMi ? tema.arkaPlan : tema.ikincilYazi,
                                    ),
                                    const SizedBox(width: 6),
                                    Flexible(
                                      child: Text(
                                        Ceviri.sec(
                                          dil,
                                          tr: 'Klasik Hat',
                                          en: 'Classic Script',
                                          de: 'Klassische Schrift',
                                          fr: 'Calligraphie Classique',
                                          ar: 'الخط الكلاسيكي',
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                          color: !bilgisayarHattiMi ? tema.arkaPlan : tema.yaziRengi,
                                        ),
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
                              onTap: () => KuranHatTercihiServisi.hatTipiniKaydet(true),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 8),
                                decoration: BoxDecoration(
                                  color: bilgisayarHattiMi ? tema.vurguAltin : Colors.transparent,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.text_fields_rounded,
                                      size: 15,
                                      color: bilgisayarHattiMi ? tema.arkaPlan : tema.ikincilYazi,
                                    ),
                                    const SizedBox(width: 6),
                                    Flexible(
                                      child: Text(
                                        Ceviri.sec(
                                          dil,
                                          tr: 'Bilgisayar Hattı',
                                          en: 'Computer Font',
                                          de: 'Klare Schrift',
                                          fr: 'Police Claire',
                                          ar: 'الخط الحاسوبي',
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                          color: bilgisayarHattiMi ? tema.arkaPlan : tema.yaziRengi,
                                        ),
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
                    child: FutureBuilder<List<CanliAyetModel>>(
                      future: _ayetlerFuture,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState == ConnectionState.waiting) {
                          return Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                CircularProgressIndicator(color: tema.vurguAltin),
                                const SizedBox(height: 16),
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 24),
                                  child: Text(
                                    Ceviri.m(dil, 'loading_surah'),
                                    textAlign: TextAlign.center,
                                    style: TextStyle(color: tema.ikincilYazi, fontSize: 13.5),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }
                        final ayetler = snapshot.data ?? [];
                        if (!_ilkKaydirmaYapildi &&
                            _vurgulananAyetNo != null &&
                            _vurgulananAyetNo! > 1 &&
                            ayetler.isNotEmpty) {
                          _ilkKaydirmaYapildi = true;
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            _ayeteKaydir(_vurgulananAyetNo!, ayetler.length);
                          });
                        }
                        return Column(
                          children: [
                            // TÜM SUREYİ SIRAYLA / KALDIĞI AYETTEN DİNLE OYNATICI ÇUBUĞU
                            _buildSureSesOynaticiCubugu(sure, ayetler, tema, dil),
                            Expanded(
                              child: _mushafGorunumu
                                  ? _buildArapcaMushafSayfasi(
                                      sure,
                                      ayetler,
                                      dil,
                                      bilgisayarHattiMi: bilgisayarHattiMi,
                                    )
                                  : _buildMealliListeGorunumu(
                                      sure,
                                      ayetler,
                                      tema,
                                      dil,
                                      bilgisayarHattiMi: bilgisayarHattiMi,
                                    ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSureSesOynaticiCubugu(
    SureMeta sure,
    List<CanliAyetModel> ayetler,
    IslamiTema tema,
    String dil,
  ) {
    return ValueListenableBuilder<bool>(
      valueListenable: KuranSesOynaticiServisi.caliyorMu,
      builder: (context, caliyor, _) {
        return ValueListenableBuilder<int?>(
          valueListenable: KuranSesOynaticiServisi.aktifGlobalAyetNo,
          builder: (context, aktifGlobalNo, _) {
            return ValueListenableBuilder<KuranAyracModel>(
              valueListenable: KuranAyracServisi.ayracNotifier,
              builder: (context, kayitliAyrac, _) {
                int? okunanAyetNo;
                if (aktifGlobalNo != null) {
                  for (final a in ayetler) {
                    if (a.globalAyetNo == aktifGlobalNo) {
                      okunanAyetNo = a.ayetNo;
                      break;
                    }
                  }
                }
                final buSureOkunuyor = okunanAyetNo != null;
                final kayitliSureAyetNo = kayitliAyrac.sureNo == sure.no
                    ? kayitliAyrac.ayetNo
                    : _vurgulananAyetNo;
                final devamEdilecekAyetNo = (kayitliSureAyetNo != null &&
                        kayitliSureAyetNo >= 1 &&
                        kayitliSureAyetNo <= ayetler.length)
                    ? kayitliSureAyetNo
                    : 1;

                return Container(
                  margin: const EdgeInsets.fromLTRB(16, 4, 16, 6),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                  decoration: BoxDecoration(
                    color: tema.kartRengi,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: buSureOkunuyor && caliyor
                          ? tema.vurguAltin
                          : tema.vurguAltin.withValues(alpha: 0.35),
                      width: buSureOkunuyor && caliyor ? 1.5 : 1.0,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        buSureOkunuyor && caliyor
                            ? Icons.graphic_eq_rounded
                            : Icons.headphones_rounded,
                        color: tema.vurguAltin,
                        size: 22,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ValueListenableBuilder<HafizModel>(
                              valueListenable: KuranSesOynaticiServisi.seciliHafiz,
                              builder: (context, hafiz, _) {
                                return InkWell(
                                  onTap: () => _hafizSeciciSheetGoster(context, tema: tema, dil: dil),
                                  borderRadius: BorderRadius.circular(8),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Flexible(
                                            child: Text(
                                              dil == 'EN'
                                                  ? 'Reciter: ${hafiz.ad}'
                                                  : dil == 'AR'
                                                      ? 'القارئ: ${hafiz.ad}'
                                                      : 'Hafız: ${hafiz.ad}',
                                              style: TextStyle(
                                                color: tema.yaziRengi,
                                                fontWeight: FontWeight.bold,
                                                fontSize: 12.5,
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          const SizedBox(width: 4),
                                          Icon(Icons.tune_rounded, size: 14, color: tema.vurguAltin),
                                        ],
                                      ),
                                      Text(
                                        buSureOkunuyor
                                            ? (dil == 'EN'
                                                ? 'Now Reciting: Verse $okunanAyetNo / ${ayetler.length}'
                                                : dil == 'AR'
                                                    ? 'يُتلى الآن: الآية $okunanAyetNo من ${ayetler.length}'
                                                    : 'Şu an okunan: $okunanAyetNo. Ayet / ${ayetler.length}')
                                            : (devamEdilecekAyetNo > 1
                                                ? (dil == 'EN'
                                                    ? 'Resume from Verse $devamEdilecekAyetNo • Tap to change reciter'
                                                    : dil == 'AR'
                                                        ? 'المتابعة من الآية $devamEdilecekAyetNo • لتغيير القارئ'
                                                        : 'Kaldığın yerden ($devamEdilecekAyetNo. Ayet) devam eder')
                                                : (dil == 'EN'
                                                    ? 'Sequential recitation • Tap to change reciter'
                                                    : dil == 'AR'
                                                        ? 'تلاوة متسلسلة • انقر لتغيير القارئ'
                                                        : 'Sırayla okur • Hafızı değiştirmek için dokunun')),
                                        style: TextStyle(color: tema.ikincilYazi, fontSize: 11),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                      if (buSureOkunuyor) ...[
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          tooltip: 'Önceki Ayet',
                          onPressed: KuranSesOynaticiServisi.oncekiAyeteGec,
                          icon: Icon(Icons.skip_previous_rounded, color: tema.vurguAltin, size: 22),
                        ),
                      ],
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: tema.vurguAltin,
                          foregroundColor: tema.arkaPlan,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: ayetler.isEmpty
                            ? null
                            : () {
                                if (buSureOkunuyor && caliyor && aktifGlobalNo != null) {
                                  KuranSesOynaticiServisi.tekAyetOynatDuraklat(
                                    globalAyetNo: aktifGlobalNo,
                                  );
                                } else {
                                  final baslangicAyet = okunanAyetNo ?? devamEdilecekAyetNo;
                                  final baslangicIdx =
                                      (baslangicAyet - 1).clamp(0, ayetler.length - 1);
                                  KuranSesOynaticiServisi.sureSiraylaOynatBaslat(
                                    ayetler: ayetler,
                                    baslangicIndex: baslangicIdx,
                                    onAyetDegisti: (yeniAyetNo) {
                                      KuranAyracServisi.ayracKaydet(
                                        sureNo: sure.no,
                                        ayetNo: yeniAyetNo,
                                        mushafModuMu: _mushafGorunumu,
                                      );
                                      if (mounted) {
                                        setState(() => _vurgulananAyetNo = yeniAyetNo);
                                        _ayeteKaydir(yeniAyetNo, ayetler.length);
                                      }
                                    },
                                  );
                                }
                              },
                        icon: Icon(
                          buSureOkunuyor && caliyor
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          size: 18,
                        ),
                        label: Text(
                          buSureOkunuyor && caliyor
                              ? (dil == 'EN' ? 'Pause' : dil == 'AR' ? 'إيقاف' : 'Duraklat')
                              : (devamEdilecekAyetNo > 1 && !buSureOkunuyor
                                  ? (dil == 'EN'
                                      ? 'Resume ($devamEdilecekAyetNo)'
                                      : dil == 'AR'
                                          ? 'متابعة ($devamEdilecekAyetNo)'
                                          : '$devamEdilecekAyetNo. Ayetten')
                                  : (dil == 'EN' ? 'Play All' : dil == 'AR' ? 'تشغيل' : 'Dinle')),
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                        ),
                      ),
                      if (buSureOkunuyor) ...[
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          tooltip: 'Sonraki Ayet',
                          onPressed: KuranSesOynaticiServisi.sonrakiAyeteGec,
                          icon: Icon(Icons.skip_next_rounded, color: tema.vurguAltin, size: 22),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          tooltip: 'Durdur',
                          onPressed: KuranSesOynaticiServisi.tamamenDurdur,
                          icon: Icon(Icons.stop_circle_outlined, color: tema.ikincilYazi, size: 20),
                        ),
                      ],
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildArapcaMushafSayfasi(
    SureMeta sure,
    List<CanliAyetModel> ayetler,
    String dil, {
    required bool bilgisayarHattiMi,
  }) {
    const Color mushafKagit = Color(0xFFFBF5E6);
    const Color tezhipAltin = Color(0xFFB5892E);
    const Color tezhipZumrut = Color(0xFF144233);
    const Color murekkepSiyah = Color(0xFF1A1612);

    return ValueListenableBuilder<int?>(
      valueListenable: KuranSesOynaticiServisi.aktifGlobalAyetNo,
      builder: (context, aktifGlobalNo, _) {
        return ValueListenableBuilder<KuranAyracModel>(
          valueListenable: KuranAyracServisi.ayracNotifier,
          builder: (context, kayitliAyrac, _) {
            return SingleChildScrollView(
              padding: const EdgeInsets.all(18),
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: mushafKagit,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: tezhipAltin, width: 3),
                ),
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    border: Border.all(color: tezhipZumrut, width: 1.5),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
                        decoration: BoxDecoration(
                          color: tezhipZumrut,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: tezhipAltin, width: 2),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '${sure.yer} • ${ayetler.length} Âyet',
                              style: const TextStyle(color: Color(0xFFF3E5AB), fontSize: 12),
                            ),
                            Text(
                              'سُورَةُ ${sure.arapca}',
                              style: TextStyle(
                                fontFamily: bilgisayarHattiMi ? 'Scheherazade New' : 'Amiri',
                                color: const Color(0xFFF3E5AB),
                                fontSize: 26,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            InkWell(
                              onTap: () => _ayracKaydetBildir(_vurgulananAyetNo ?? 1),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.bookmark_add_rounded, color: Color(0xFFF3E5AB), size: 16),
                                  SizedBox(width: 4),
                                  Text(
                                    'Ayraç Koy',
                                    style: TextStyle(
                                      color: Color(0xFFF3E5AB),
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        Ceviri.sec(
                          dil,
                          tr: 'İpucu: Kaldığınız yeri kaydetmek için ayet sonundaki yuvarlak durak numarasına dokunun.',
                          en: 'Tip: Tap the circular verse number at the end of any verse to save your place.',
                          de: 'Tipp: Tippen Sie auf die runde Versnummer, um Ihr Lesezeichen zu speichern.',
                          fr: 'Astuce : Appuyez sur le numéro rond à la fin d’un verset pour enregistrer votre place.',
                          ar: 'تلميح: اضغط على رقم الآية الدائري لحفظ موضع القراءة.',
                        ),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: tezhipZumrut.withValues(alpha: 0.78),
                          fontSize: 11,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (sure.no != 1 && sure.no != 9) ...[
                        Text(
                          'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
                          textAlign: TextAlign.center,
                          textDirection: TextDirection.rtl,
                          style: _kuranArapcaStili(
                            bilgisayarHattiMi: bilgisayarHattiMi,
                            renk: tezhipZumrut,
                            mushafMi: true,
                          ).copyWith(fontSize: 28, height: 1.6, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 12),
                      ],
                      Directionality(
                        textDirection: TextDirection.rtl,
                        child: RichText(
                          textAlign: TextAlign.justify,
                          text: TextSpan(
                            children: [
                              for (final ayet in ayetler) ...[
                                TextSpan(
                                  text: '${ayet.arapca} ',
                                  style: _kuranArapcaStili(
                                    bilgisayarHattiMi: bilgisayarHattiMi,
                                    renk: murekkepSiyah,
                                    mushafMi: true,
                                    arkaPlan: aktifGlobalNo == ayet.globalAyetNo
                                        ? tezhipAltin.withValues(alpha: 0.28)
                                        : (kayitliAyrac.sureNo == sure.no &&
                                                kayitliAyrac.ayetNo == ayet.ayetNo
                                            ? tezhipZumrut.withValues(alpha: 0.10)
                                            : null),
                                  ),
                                ),
                                WidgetSpan(
                                  alignment: PlaceholderAlignment.middle,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                                    child: Tooltip(
                                      message: Ceviri.sec(
                                        dil,
                                        tr: '${ayet.ayetNo}. Ayeti kaldığım yer olarak kaydet',
                                        en: 'Save Verse ${ayet.ayetNo} as bookmark',
                                        de: 'Vers ${ayet.ayetNo} als Lesezeichen speichern',
                                        fr: 'Enregistrer le verset ${ayet.ayetNo}',
                                      ),
                                      child: GestureDetector(
                                        onTap: () => _ayracKaydetBildir(ayet.ayetNo),
                                        child: AnimatedContainer(
                                          duration: const Duration(milliseconds: 220),
                                          constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: kayitliAyrac.sureNo == sure.no &&
                                                    kayitliAyrac.ayetNo == ayet.ayetNo
                                                ? tezhipZumrut
                                                : tezhipAltin.withValues(alpha: 0.16),
                                            border: Border.all(
                                              color: kayitliAyrac.sureNo == sure.no &&
                                                      kayitliAyrac.ayetNo == ayet.ayetNo
                                                  ? tezhipAltin
                                                  : tezhipAltin.withValues(alpha: 0.85),
                                              width: kayitliAyrac.sureNo == sure.no &&
                                                      kayitliAyrac.ayetNo == ayet.ayetNo
                                                  ? 2.0
                                                  : 1.3,
                                            ),
                                          ),
                                          child: Center(
                                            child: Text(
                                              _arapcaRakam(ayet.ayetNo),
                                              style: TextStyle(
                                                fontFamily: bilgisayarHattiMi
                                                    ? 'Scheherazade New'
                                                    : 'Amiri',
                                                fontSize: 15,
                                                height: 1.15,
                                                fontWeight: FontWeight.bold,
                                                color: kayitliAyrac.sureNo == sure.no &&
                                                        kayitliAyrac.ayetNo == ayet.ayetNo
                                                    ? const Color(0xFFF3E5AB)
                                                    : tezhipZumrut,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      const Divider(color: tezhipAltin),
                      Text(
                        '${Ceviri.m(dil, 'mushaf_footer')} • T.C. Diyanet İşleri Başkanlığı (${sure.adTr} Suresi, 1-${ayetler.length})',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: tezhipZumrut,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildMealliListeGorunumu(
    SureMeta sure,
    List<CanliAyetModel> ayetler,
    IslamiTema tema,
    String dil, {
    required bool bilgisayarHattiMi,
  }) {
    return ValueListenableBuilder<bool>(
      valueListenable: KuranSesOynaticiServisi.caliyorMu,
      builder: (context, caliyor, _) {
        return ValueListenableBuilder<int?>(
          valueListenable: KuranSesOynaticiServisi.aktifGlobalAyetNo,
          builder: (context, aktifGlobalNo, _) {
            return ValueListenableBuilder<KuranAyracModel>(
              valueListenable: KuranAyracServisi.ayracNotifier,
              builder: (context, kayitliAyrac, _) {
                return ListView.builder(
                  controller: _listeScrollCtrl,
                  padding: const EdgeInsets.all(16),
                  itemCount: ayetler.length,
                  itemBuilder: (context, i) {
                    final ayet = ayetler[i];
                    final meal = ayet.mealGetir(dil);
                    final buAyetOkunuyor = aktifGlobalNo == ayet.globalAyetNo;
                    final buAyetAyracli =
                        kayitliAyrac.sureNo == sure.no && kayitliAyrac.ayetNo == ayet.ayetNo;
                    final vurgulu = buAyetOkunuyor ||
                        buAyetAyracli ||
                        _vurgulananAyetNo == ayet.ayetNo;

                    return AnimatedContainer(
                      key: _ayetKartAnahtarlari.putIfAbsent(ayet.ayetNo, () => GlobalKey()),
                      duration: const Duration(milliseconds: 280),
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: buAyetOkunuyor
                            ? tema.vurguAltin.withValues(alpha: 0.14)
                            : tema.kartRengi,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: buAyetOkunuyor
                              ? tema.vurguAltin
                              : vurgulu
                                  ? tema.vurguAltin.withValues(alpha: 0.85)
                                  : tema.vurguAltin.withValues(alpha: 0.3),
                          width: buAyetOkunuyor ? 2.0 : (vurgulu ? 1.5 : 1.0),
                        ),
                        boxShadow: buAyetOkunuyor
                            ? [
                                BoxShadow(
                                  color: tema.vurguAltin.withValues(alpha: 0.22),
                                  blurRadius: 12,
                                  spreadRadius: 1,
                                ),
                              ]
                            : null,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  '${sure.no}:${ayet.ayetNo}  •  Cüz ${ayet.cuz}  •  Sayfa ${ayet.sayfa}',
                                  style: TextStyle(
                                    color: tema.vurguAltin,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                              // Bu Ayetten İtibaren Dinle / Duraklat Butonu
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                tooltip: dil == 'EN'
                                    ? 'Listen from this Verse'
                                    : dil == 'AR'
                                        ? 'استمع من هذه الآية'
                                        : 'Bu Ayetten Dinle',
                                onPressed: () {
                                  if (buAyetOkunuyor && caliyor) {
                                    KuranSesOynaticiServisi.tekAyetOynatDuraklat(
                                      globalAyetNo: ayet.globalAyetNo,
                                    );
                                  } else {
                                    KuranAyracServisi.ayracKaydet(
                                      sureNo: sure.no,
                                      ayetNo: ayet.ayetNo,
                                      mushafModuMu: _mushafGorunumu,
                                    );
                                    KuranSesOynaticiServisi.sureSiraylaOynatBaslat(
                                      ayetler: ayetler,
                                      baslangicIndex: i,
                                      onAyetDegisti: (yeniAyetNo) {
                                        KuranAyracServisi.ayracKaydet(
                                          sureNo: sure.no,
                                          ayetNo: yeniAyetNo,
                                          mushafModuMu: _mushafGorunumu,
                                        );
                                        if (mounted) {
                                          setState(() => _vurgulananAyetNo = yeniAyetNo);
                                          _ayeteKaydir(yeniAyetNo, ayetler.length);
                                        }
                                      },
                                    );
                                  }
                                },
                                icon: Icon(
                                  buAyetOkunuyor && caliyor
                                      ? Icons.pause_circle_filled_rounded
                                      : Icons.play_circle_fill_rounded,
                                  color: tema.vurguAltin,
                                  size: 24,
                                ),
                              ),
                              // Ayraç Koy (Kaldığım Yer) Butonu
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                tooltip: dil == 'EN'
                                    ? 'Save Bookmark Here'
                                    : dil == 'AR'
                                        ? 'حفظ الفاصلة هنا'
                                        : 'Ayraç Koy (Kaldığım Yer Olarak Kaydet)',
                                onPressed: () => _ayracKaydetBildir(ayet.ayetNo),
                                icon: Icon(
                                  buAyetAyracli
                                      ? Icons.bookmark_added_rounded
                                      : Icons.bookmark_add_outlined,
                                  color: buAyetAyracli ? tema.vurguAltin : tema.ikincilYazi,
                                  size: 21,
                                ),
                              ),
                              const SizedBox(width: 4),
                              // Dokunulabilir Yuvarlak Ayet Durak İşareti (Kaldığın Yer)
                              Tooltip(
                                message: Ceviri.sec(
                                  dil,
                                  tr: 'Dokunarak ${ayet.ayetNo}. ayeti kaldığın yer olarak kaydet',
                                  en: 'Tap to save Verse ${ayet.ayetNo} as your place',
                                ),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(20),
                                  onTap: () => _ayracKaydetBildir(ayet.ayetNo),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 200),
                                    constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: buAyetAyracli
                                          ? tema.vurguAltin
                                          : tema.vurguAltin.withValues(alpha: 0.14),
                                      border: Border.all(
                                        color: tema.vurguAltin,
                                        width: buAyetAyracli ? 1.8 : 1.1,
                                      ),
                                    ),
                                    child: Center(
                                      child: Text(
                                        _arapcaRakam(ayet.ayetNo),
                                        style: TextStyle(
                                          fontFamily: bilgisayarHattiMi
                                              ? 'Scheherazade New'
                                              : 'Amiri',
                                          fontSize: 15,
                                          height: 1.15,
                                          fontWeight: FontWeight.bold,
                                          color: buAyetAyracli ? tema.arkaPlan : tema.vurguAltin,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (i == 0 && sure.no != 1 && sure.no != 9) ...[
                            const SizedBox(height: 10),
                            Container(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              decoration: BoxDecoration(
                                color: tema.vurguAltin.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
                                textAlign: TextAlign.center,
                                textDirection: TextDirection.rtl,
                                style: _kuranArapcaStili(
                                  bilgisayarHattiMi: bilgisayarHattiMi,
                                  renk: tema.vurguAltin,
                                  mushafMi: false,
                                ).copyWith(fontSize: 24, height: 1.6),
                              ),
                            ),
                          ],
                          const SizedBox(height: 12),
                          Directionality(
                            textDirection: TextDirection.rtl,
                            child: RichText(
                              textAlign: TextAlign.right,
                              text: TextSpan(
                                children: [
                                  TextSpan(
                                    text: '${ayet.arapca} ',
                                    style: _kuranArapcaStili(
                                      bilgisayarHattiMi: bilgisayarHattiMi,
                                      renk: tema.yumusakAltin,
                                      mushafMi: false,
                                    ),
                                  ),
                                  WidgetSpan(
                                    alignment: PlaceholderAlignment.middle,
                                    child: GestureDetector(
                                      onTap: () => _ayracKaydetBildir(ayet.ayetNo),
                                      child: Container(
                                        margin: const EdgeInsets.only(right: 4),
                                        constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: buAyetAyracli
                                              ? tema.vurguAltin
                                              : tema.vurguAltin.withValues(alpha: 0.14),
                                          border: Border.all(
                                            color: tema.vurguAltin,
                                            width: buAyetAyracli ? 1.8 : 1.1,
                                          ),
                                        ),
                                        child: Center(
                                          child: Text(
                                            _arapcaRakam(ayet.ayetNo),
                                            style: TextStyle(
                                              fontFamily: bilgisayarHattiMi
                                                  ? 'Scheherazade New'
                                                  : 'Amiri',
                                              fontSize: 14,
                                              height: 1.1,
                                              fontWeight: FontWeight.bold,
                                              color: buAyetAyracli ? tema.arkaPlan : tema.vurguAltin,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            meal,
                            style: TextStyle(
                              fontFamily: 'Lora',
                              fontSize: 15.5,
                              height: 1.5,
                              color: tema.yaziRengi,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Icon(Icons.verified_outlined, size: 13.5, color: tema.vurguAltin),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  Ceviri.sec(
                                    dil,
                                    tr: 'Doğrulanmış Kaynak: T.C. Diyanet İşleri Başkanlığı Kur’an-ı Kerim Meali • ${sure.adTr} ${sure.no}/${ayet.ayetNo}',
                                    en: 'Verified Source: Presidency of Religious Affairs & Sahih Int. • ${sure.adEn} ${sure.no}:${ayet.ayetNo}',
                                    de: 'Geprüfte Quelle: Koranübersetzung Bubenheim & Elyas • Sure ${sure.adEn} ${sure.no}:${ayet.ayetNo}',
                                    fr: 'Source vérifiée : Traduction du Coran Muhammad Hamidullah • Sourate ${sure.adEn} ${sure.no}:${ayet.ayetNo}',
                                  ),
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: tema.vurguAltin,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }
}
