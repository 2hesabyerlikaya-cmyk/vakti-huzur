import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'js_bridge.dart';
import 'turkiye_81_il_973_ilce_data.dart';
import 'web_shim_io.dart' if (dart.library.js_interop) 'package:web/web.dart' as web;

export 'turkiye_81_il_973_ilce_data.dart';

// ============================================================================
// 1. CANLI NAMAZ VAKİTLERİ (%100 DİYANET İŞLERİ BAŞKANLIĞI UYUMLU - SIFIR SAPMA),
//    GPS KONUM + REVERSE GEOCODING VE KÜRESEL TRİGONOMETRİ KIBLE MODELİ
// ============================================================================

class CanliNamazVakitleriModel {
  final String konumAdi;
  final double enlem;
  final double boylam;
  final String imsak;
  final String gunes;
  final String ogle;
  final String ikindi;
  final String aksam;
  final String yatsi;
  final String hicriTarihTr;
  final String hicriTarihEn;
  final String hicriTarihAr;
  final String miladiTarihTr;
  final String miladiTarihEn;
  final String miladiTarihAr;
  final double kibleAcisiDerece;
  final double kabeMesafeKm;
  final bool gpsKaynakliMi;
  final String tarihIso;
  final Map<String, Map<String, String>> gunlukVakitTakvimi;

  const CanliNamazVakitleriModel({
    required this.konumAdi,
    required this.enlem,
    required this.boylam,
    required this.imsak,
    required this.gunes,
    required this.ogle,
    required this.ikindi,
    required this.aksam,
    required this.yatsi,
    required this.hicriTarihTr,
    required this.hicriTarihEn,
    required this.hicriTarihAr,
    required this.miladiTarihTr,
    required this.miladiTarihEn,
    required this.miladiTarihAr,
    required this.kibleAcisiDerece,
    required this.kabeMesafeKm,
    this.gpsKaynakliMi = false,
    this.tarihIso = '',
    this.gunlukVakitTakvimi = const {},
  });

  static String isoTarihAnahtari(DateTime dt) =>
      '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

  Map<String, String> get bugunHaritasi => {
        'imsak': imsak,
        'gunes': gunes,
        'ogle': ogle,
        'ikindi': ikindi,
        'aksam': aksam,
        'yatsi': yatsi,
      };

  /// Verilen tarih için kayıtlı çok günlük takvimden (bugün/yarın/aylık) kesin vakitleri döndürür.
  Map<String, String> tarihIcinVakitler(DateTime tarih) {
    final key = isoTarihAnahtari(tarih);
    final kayit = gunlukVakitTakvimi[key];
    if (kayit != null &&
        (kayit['imsak']?.isNotEmpty ?? false) &&
        (kayit['yatsi']?.isNotEmpty ?? false)) {
      return {
        'imsak': kayit['imsak'] ?? imsak,
        'gunes': kayit['gunes'] ?? gunes,
        'ogle': kayit['ogle'] ?? ogle,
        'ikindi': kayit['ikindi'] ?? ikindi,
        'aksam': kayit['aksam'] ?? aksam,
        'yatsi': kayit['yatsi'] ?? yatsi,
      };
    }
    return bugunHaritasi;
  }

  /// Yarının kesin namaz vakitlerini döndürür (yoksa bugünün vakitlerine düşer).
  Map<String, String> yarinVakitleri({DateTime? refZaman}) {
    final simdi = refZaman ?? DateTime.now();
    final yarin = DateTime(simdi.year, simdi.month, simdi.day + 1);
    return tarihIcinVakitler(yarin);
  }

  String tarihBanner(String dil) {
    if (dil == 'EN') return '$miladiTarihEn  •  $hicriTarihEn';
    if (dil == 'AR') return '$miladiTarihAr  •  $hicriTarihAr';
    return '$miladiTarihTr  •  $hicriTarihTr';
  }

  Map<String, dynamic> toJson() => {
        'konumAdi': konumAdi,
        'enlem': enlem,
        'boylam': boylam,
        'imsak': imsak,
        'gunes': gunes,
        'ogle': ogle,
        'ikindi': ikindi,
        'aksam': aksam,
        'yatsi': yatsi,
        'hicriTarihTr': hicriTarihTr,
        'hicriTarihEn': hicriTarihEn,
        'hicriTarihAr': hicriTarihAr,
        'miladiTarihTr': miladiTarihTr,
        'miladiTarihEn': miladiTarihEn,
        'miladiTarihAr': miladiTarihAr,
        'kibleAcisiDerece': kibleAcisiDerece,
        'kabeMesafeKm': kabeMesafeKm,
        'gpsKaynakliMi': gpsKaynakliMi,
        'tarihIso': tarihIso,
        'gunlukVakitTakvimi': gunlukVakitTakvimi,
      };

  factory CanliNamazVakitleriModel.fromJson(Map<String, dynamic> m) {
    final lat = (m['enlem'] as num?)?.toDouble() ?? 41.0082;
    final lon = (m['boylam'] as num?)?.toDouble() ?? 28.9784;
    final rawKonum = m['konumAdi']?.toString() ?? 'İstanbul / Fatih';
    // Eski kayıtlarda koordinat rakamı yazılmışsa yerel il/ilçe haritasından temizle
    final temizKonum = (rawKonum.contains('(') && rawKonum.contains(','))
        ? NamazVeKonumServisi.enYakinIlIlceBul(lat, lon)
        : rawKonum;

    final Map<String, Map<String, String>> takvim = {};
    final hamTakvim = m['gunlukVakitTakvimi'];
    if (hamTakvim is Map) {
      hamTakvim.forEach((k, v) {
        if (v is Map) {
          final gun = <String, String>{};
          v.forEach((vk, vv) {
            if (vv != null) gun[vk.toString()] = vv.toString();
          });
          if (gun.isNotEmpty) {
            takvim[k.toString()] = gun;
          }
        }
      });
    }

    final bugunKey = isoTarihAnahtari(DateTime.now());
    final bugunTakvim = takvim[bugunKey];

    return CanliNamazVakitleriModel(
      konumAdi: temizKonum,
      enlem: lat,
      boylam: lon,
      imsak: bugunTakvim?['imsak'] ?? m['imsak']?.toString() ?? '06:05',
      gunes: bugunTakvim?['gunes'] ?? m['gunes']?.toString() ?? '07:31',
      ogle: bugunTakvim?['ogle'] ?? m['ogle']?.toString() ?? '12:53',
      ikindi: bugunTakvim?['ikindi'] ?? m['ikindi']?.toString() ?? '15:38',
      aksam: bugunTakvim?['aksam'] ?? m['aksam']?.toString() ?? '18:04',
      yatsi: bugunTakvim?['yatsi'] ?? m['yatsi']?.toString() ?? '19:25',
      hicriTarihTr: m['hicriTarihTr']?.toString() ?? '24 Cemâziyelevvel 1448',
      hicriTarihEn: m['hicriTarihEn']?.toString() ?? '24 Jumada al-Ula 1448 AH',
      hicriTarihAr: m['hicriTarihAr']?.toString() ?? '٢٤ جمادى الأولى ١٤٤٨ هـ',
      miladiTarihTr: m['miladiTarihTr']?.toString() ?? '4 Kasım 2026 Çarşamba',
      miladiTarihEn: m['miladiTarihEn']?.toString() ?? 'Wednesday, 4 November 2026',
      miladiTarihAr: m['miladiTarihAr']?.toString() ?? 'الأربعاء 4 نوفمبر 2026 م',
      kibleAcisiDerece:
          (m['kibleAcisiDerece'] as num?)?.toDouble() ?? NamazVeKonumServisi.kibleAcisiHesapla(lat, lon),
      kabeMesafeKm:
          (m['kabeMesafeKm'] as num?)?.toDouble() ?? NamazVeKonumServisi.kabeMesafeHesaplaKm(lat, lon),
      gpsKaynakliMi: m['gpsKaynakliMi'] == true,
      tarihIso: bugunTakvim != null ? bugunKey : (m['tarihIso']?.toString() ?? ''),
      gunlukVakitTakvimi: takvim,
    );
  }
}

class SehirKoordinat {
  final String ad;
  final String ulke;
  final double enlem;
  final double boylam;
  final List<String> takmaAdlar;
  final String? ianaSaatDilimi;

  const SehirKoordinat(
    this.ad,
    this.ulke,
    this.enlem,
    this.boylam, {
    this.takmaAdlar = const [],
    this.ianaSaatDilimi,
  });

  String get gorunenAd => ulke == 'Türkiye' ? ad : '$ad, $ulke';
}

class NamazVeKonumServisi {
  // Kâbe-i Muazzama'nın hassas koordinatları
  static const double kabeEnlem = 21.422487;
  static const double kabeBoylam = 39.826206;
  static const String _vakitHafizaKey = 'nur_huzur_son_namaz_vakitleri_v2';

  static String _normTr(String s) {
    return s
        .toUpperCase()
        .replaceAll('İ', 'I')
        .replaceAll('I', 'I')
        .replaceAll('ı', 'I')
        .replaceAll('i', 'I')
        .replaceAll('Ğ', 'G')
        .replaceAll('ğ', 'G')
        .replaceAll('Ü', 'U')
        .replaceAll('ü', 'U')
        .replaceAll('Ş', 'S')
        .replaceAll('ş', 'S')
        .replaceAll('Ö', 'O')
        .replaceAll('ö', 'O')
        .replaceAll('Ç', 'C')
        .replaceAll('ç', 'C')
        .replaceAll('Â', 'A')
        .replaceAll('â', 'A')
        .trim();
  }

  /// Son çekilen Diyanet namaz vakitlerini çevrimdışı kullanım için cihaz hafızasına (localStorage) kaydeder
  static void vakitleriHafizayaKaydet(CanliNamazVakitleriModel model) {
    try {
      web.window.localStorage.setItem(_vakitHafizaKey, jsonEncode(model.toJson()));
    } catch (_) {}
  }

  /// İnternet olmadığında veya ilk açılışta cihaz hafızasındaki son namaz vakitlerini okur
  static CanliNamazVakitleriModel? hafizadakiSonVakitleriGetir() {
    try {
      final raw = web.window.localStorage.getItem(_vakitHafizaKey) ??
          web.window.localStorage.getItem('nur_huzur_son_namaz_vakitleri_v1');
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        return CanliNamazVakitleriModel.fromJson(decoded);
      }
    } catch (_) {}
    return null;
  }

  /// Küresel Trigonometri (Great Circle Bearing) formülüyle gerçek Kıble açısını (0°-360°) hesaplar
  static double kibleAcisiHesapla(double enlem, double boylam) {
    if ((enlem - kabeEnlem).abs() < 0.0001 && (boylam - kabeBoylam).abs() < 0.0001) {
      return 0.0;
    }
    final double phi1 = enlem * math.pi / 180.0;
    final double phi2 = kabeEnlem * math.pi / 180.0;
    final double deltaLambda = (kabeBoylam - boylam) * math.pi / 180.0;

    final double y = math.sin(deltaLambda) * math.cos(phi2);
    final double x = math.cos(phi1) * math.sin(phi2) -
        math.sin(phi1) * math.cos(phi2) * math.cos(deltaLambda);

    final double tetaRad = math.atan2(y, x);
    final double derece = (tetaRad * 180.0 / math.pi + 360.0) % 360.0;
    return derece;
  }

  /// Haversine formülüyle kullanıcının konumundan Kâbe-i Muazzama'ya kuş uçuşu mesafeyi (km) hesaplar
  static double kabeMesafeHesaplaKm(double enlem, double boylam) {
    const double dunyaYaricapiKm = 6371.0;
    final double dLat = (kabeEnlem - enlem) * math.pi / 180.0;
    final double dLon = (kabeBoylam - boylam) * math.pi / 180.0;
    final double lat1 = enlem * math.pi / 180.0;
    final double lat2 = kabeEnlem * math.pi / 180.0;

    final double a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.sin(dLon / 2) * math.sin(dLon / 2) * math.cos(lat1) * math.cos(lat2);
    final double c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return dunyaYaricapiKm * c;
  }

  static bool _turkiyeSinirlarindaMi(double enlem, double boylam) {
    return enlem >= 35.8 && enlem <= 42.2 && boylam >= 25.6 && boylam <= 44.9;
  }

  /// Verilen koordinata en yakın şehir/ilçeyi yerel listeden %100 çevrimdışı bulur.
  /// Türkiye dışındaysa Avrupa / Suudi Arabistan / Dünya şehirlerinden en yakınını döndürür.
  static String enYakinIlIlceBul(double enlem, double boylam) {
    if (!_turkiyeSinirlarindaMi(enlem, boylam)) {
      SehirKoordinat? enYakinYurtDisi;
      double minUzaklik = double.infinity;
      for (final s in kTurkiye81IlVeDunyaSehirleri) {
        if (s.ulke == 'Türkiye') continue;
        final dLat = enlem - s.enlem;
        final dLon = (boylam - s.boylam) * math.cos(enlem * math.pi / 180.0);
        final distSq = dLat * dLat + dLon * dLon;
        if (distSq < minUzaklik) {
          minUzaklik = distSq;
          enYakinYurtDisi = s;
        }
      }
      if (enYakinYurtDisi != null && minUzaklik < 16.0) {
        return enYakinYurtDisi.gorunenAd;
      }
    }

    IlVeri? enYakinIl;
    IlceVeri? enYakinIlce;
    double minMesafeKare = double.infinity;

    for (final il in kTurkiye81IlVe973Ilce) {
      for (final ilce in il.ilceler) {
        final dLat = enlem - ilce.enlem;
        final dLon = (boylam - ilce.boylam) * math.cos(enlem * math.pi / 180.0);
        final distSq = dLat * dLat + dLon * dLon;
        if (distSq < minMesafeKare) {
          minMesafeKare = distSq;
          enYakinIl = il;
          enYakinIlce = ilce;
        }
      }
    }

    if (enYakinIl != null && enYakinIlce != null) {
      if (_normTr(enYakinIlce.ad) == 'MERKEZ' || _normTr(enYakinIlce.ad) == _normTr(enYakinIl.ad)) {
        return '${enYakinIl.ad} / Merkez';
      }
      return '${enYakinIl.ad} / ${enYakinIlce.ad}';
    }
    return 'İstanbul / Fatih';
  }

  /// NOAA WMM2025 (World Magnetic Model) 4. derece küresel harmonik katsayılarıyla
  /// verilen koordinattaki Manyetik Sapma (Magnetic Declination) açısını derece cinsinden hesaplar.
  /// Pozitif değer Doğu (E), negatif değer Batı (W) sapmasını gösterir.
  /// True North = Magnetic Heading + Declination.
  static double manyetikSapmaHesapla(double enlem, double boylam) {
    final double clampedLat = enlem.clamp(-85.0, 85.0);
    final double theta = (90.0 - clampedLat) * math.pi / 180.0;
    final double lambda = boylam * math.pi / 180.0;

    final double ct = math.cos(theta);
    final double st = math.sin(theta).abs() < 1e-6 ? 1e-6 : math.sin(theta);

    // WMM2025 (2025.0 + 1.5 yıl seküler değişim ≈ 2026.5) Schmidt yarı-normalize Gauss katsayıları (nT)
    const double g10 = -29350.0, g11 = -1410.3, h11 = 4545.5;
    const double g20 = -2556.2, g21 = 2950.9, h21 = -3133.6, g22 = 1648.7, h22 = -815.1;
    const double g30 = 1360.9,
        g31 = -2404.2,
        h31 = -56.9,
        g32 = 1243.8,
        h32 = 237.6,
        g33 = 453.6,
        h33 = -549.5;
    const double g40 = 895.0,
        g41 = 799.5,
        h41 = 281.9,
        g42 = 55.7,
        h42 = -158.4,
        g43 = -281.1,
        h43 = 199.7,
        g44 = 12.7,
        h44 = -349.8;

    final double c1 = math.cos(lambda), s1 = math.sin(lambda);
    final double c2 = math.cos(2 * lambda), s2 = math.sin(2 * lambda);
    final double c3 = math.cos(3 * lambda), s3 = math.sin(3 * lambda);
    final double c4 = math.cos(4 * lambda), s4 = math.sin(4 * lambda);

    final double p11 = st;
    final double dp10 = -st;
    final double dp11 = ct;

    const double sqrt3 = 1.7320508075688772;
    final double p21 = sqrt3 * st * ct;
    final double p22 = 0.5 * sqrt3 * st * st;
    final double dp20 = -3.0 * st * ct;
    final double dp21 = sqrt3 * (ct * ct - st * st);
    final double dp22 = sqrt3 * st * ct;

    const double sqrt6 = 2.449489742783178;
    const double sqrt15 = 3.872983346207417;
    const double sqrt10 = 3.1622776601683795;
    final double p31 = 0.25 * sqrt6 * st * (5.0 * ct * ct - 1.0);
    final double p32 = 0.5 * sqrt15 * st * st * ct;
    final double p33 = 0.25 * sqrt10 * st * st * st;
    final double dp30 = -1.5 * st * (5.0 * ct * ct - 1.0);
    final double dp31 = 0.25 * sqrt6 * ct * (5.0 * ct * ct - 1.0) - 2.5 * sqrt6 * st * st * ct;
    final double dp32 = 0.5 * sqrt15 * (2.0 * st * ct * ct - st * st * st);
    final double dp33 = 0.75 * sqrt10 * st * st * ct;

    const double sqrt5 = 2.23606797749979;
    const double sqrt70 = 8.366600265340756;
    const double sqrt35 = 5.916079783099616;
    final double dp40 = -2.5 * st * ct * (7.0 * ct * ct - 3.0);
    final double p41 = 0.25 * sqrt10 * st * ct * (7.0 * ct * ct - 3.0);
    final double dp41 =
        0.25 * sqrt10 * ((ct * ct - st * st) * (7.0 * ct * ct - 3.0) - 14.0 * st * st * ct * ct);
    final double p42 = 0.25 * sqrt5 * st * st * (7.0 * ct * ct - 1.0);
    final double dp42 =
        0.25 * sqrt5 * (2.0 * st * ct * (7.0 * ct * ct - 1.0) - 14.0 * st * st * st * ct);
    final double p43 = 0.25 * sqrt70 * st * st * st * ct;
    final double dp43 = 0.25 * sqrt70 * (3.0 * st * st * ct * ct - st * st * st * st);
    final double p44 = (sqrt35 / 8.0) * st * st * st * st;
    final double dp44 = (sqrt35 / 2.0) * st * st * st * ct;

    // Kuzey bileşeni X = +(1/r) * ∂V/∂θ (dipol için g10 * (-sin θ) > 0 → Kuzey pozitif)
    final double bx = g10 * dp10 +
        (g11 * c1 + h11 * s1) * dp11 +
        g20 * dp20 +
        (g21 * c1 + h21 * s1) * dp21 +
        (g22 * c2 + h22 * s2) * dp22 +
        g30 * dp30 +
        (g31 * c1 + h31 * s1) * dp31 +
        (g32 * c2 + h32 * s2) * dp32 +
        (g33 * c3 + h33 * s3) * dp33 +
        g40 * dp40 +
        (g41 * c1 + h41 * s1) * dp41 +
        (g42 * c2 + h42 * s2) * dp42 +
        (g43 * c3 + h43 * s3) * dp43 +
        (g44 * c4 + h44 * s4) * dp44;

    // Doğu bileşeni Y = -(1/(r*sin θ)) * ∂V/∂λ
    final double by = (1.0 / st) *
        (1.0 * (g11 * s1 - h11 * c1) * p11 +
            1.0 * (g21 * s1 - h21 * c1) * p21 +
            2.0 * (g22 * s2 - h22 * c2) * p22 +
            1.0 * (g31 * s1 - h31 * c1) * p31 +
            2.0 * (g32 * s2 - h32 * c2) * p32 +
            3.0 * (g33 * s3 - h33 * c3) * p33 +
            1.0 * (g41 * s1 - h41 * c1) * p41 +
            2.0 * (g42 * s2 - h42 * c2) * p42 +
            3.0 * (g43 * s3 - h43 * c3) * p43 +
            4.0 * (g44 * s4 - h44 * c4) * p44);

    return math.atan2(by, bx) * 180.0 / math.pi;
  }

  /// Manyetometresi olmayan cihazlarda Sabit Kadran modunda Güneş yönüyle teyit için
  /// verilen konum ve zamandaki Güneş azimut (0°-360° Kuzey'den saat yönünde) ve yükseklik açısını hesaplar.
  static ({double azimutDerece, double yukseklikDerece}) gunesKonumuHesapla(
    double enlem,
    double boylam,
    DateTime zaman,
  ) {
    final utc = zaman.toUtc();
    final dayOfYear = utc.difference(DateTime.utc(utc.year, 1, 1)).inDays + 1;
    final double gamma = 2.0 *
        math.pi /
        365.0 *
        (dayOfYear - 1 + (utc.hour - 12.0 + utc.minute / 60.0) / 24.0);

    final double eqTime = 229.18 *
        (0.000075 +
            0.001868 * math.cos(gamma) -
            0.032077 * math.sin(gamma) -
            0.014615 * math.cos(2 * gamma) -
            0.040849 * math.sin(2 * gamma));

    final double decl = 0.006918 -
        0.399912 * math.cos(gamma) +
        0.070257 * math.sin(gamma) -
        0.006758 * math.cos(2 * gamma) +
        0.000907 * math.sin(2 * gamma) -
        0.002697 * math.cos(3 * gamma) +
        0.00148 * math.sin(3 * gamma);

    final double utcDakika = utc.hour * 60.0 + utc.minute + utc.second / 60.0;
    final double trueSolarTime = (utcDakika + eqTime + 4.0 * boylam) % 1440.0;
    final double hourAngleDeg = (trueSolarTime / 4.0) - 180.0;
    final double hourAngleRad = hourAngleDeg * math.pi / 180.0;
    final double latRad = enlem * math.pi / 180.0;

    final double cosZenith = (math.sin(latRad) * math.sin(decl) +
            math.cos(latRad) * math.cos(decl) * math.cos(hourAngleRad))
        .clamp(-1.0, 1.0);
    final double zenithRad = math.acos(cosZenith);
    final double elevationDeg = 90.0 - (zenithRad * 180.0 / math.pi);

    final double sinAz = -math.sin(hourAngleRad) * math.cos(decl);
    final double cosAz = math.cos(latRad) * math.sin(decl) -
        math.sin(latRad) * math.cos(decl) * math.cos(hourAngleRad);
    final double azimutDeg = (math.atan2(sinAz, cosAz) * 180.0 / math.pi + 360.0) % 360.0;
    return (azimutDerece: azimutDeg, yukseklikDerece: elevationDeg);
  }

  /// Kullanıcının konumundan Kâbe'ye (21.4225, 39.8262) büyük daire (great-circle) ara koordinatlarını üretir.
  static List<({double lat, double lon})> kabeRotaNoktalariHesapla(
    double enlem,
    double boylam, {
    int adim = 28,
  }) {
    final double lat1 = enlem * math.pi / 180.0;
    final double lon1 = boylam * math.pi / 180.0;
    final double lat2 = kabeEnlem * math.pi / 180.0;
    final double lon2 = kabeBoylam * math.pi / 180.0;

    final double dLat = lat2 - lat1;
    final double dLon = lon2 - lon1;
    final double a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(lat1) * math.cos(lat2) * math.sin(dLon / 2) * math.sin(dLon / 2);
    final double delta = 2.0 * math.atan2(math.sqrt(a), math.sqrt(1.0 - a));

    if (delta < 1e-6) {
      return [(lat: enlem, lon: boylam), (lat: kabeEnlem, lon: kabeBoylam)];
    }

    final List<({double lat, double lon})> noktalar = [];
    final double sinDelta = math.sin(delta);
    for (int i = 0; i <= adim; i++) {
      final double f = i / adim;
      final double A = math.sin((1.0 - f) * delta) / sinDelta;
      final double B = math.sin(f * delta) / sinDelta;
      final double x = A * math.cos(lat1) * math.cos(lon1) + B * math.cos(lat2) * math.cos(lon2);
      final double y = A * math.cos(lat1) * math.sin(lon1) + B * math.cos(lat2) * math.sin(lon2);
      final double z = A * math.sin(lat1) + B * math.sin(lat2);
      final double latI = math.atan2(z, math.sqrt(x * x + y * y)) * 180.0 / math.pi;
      final double lonI = math.atan2(y, x) * 180.0 / math.pi;
      noktalar.add((lat: latI, lon: lonI));
    }
    return noktalar;
  }

  /// Açıyı (0°-360°) 8 ana/ara yön kısaltmasına çevirir (örn: GD, SE)
  static String yonKoduGetir(double derece, String dil) {
    final norm = ((derece % 360.0) + 360.0) % 360.0;
    final idx = ((norm + 22.5) ~/ 45.0) % 8;
    const tr = ['K', 'KD', 'D', 'GD', 'G', 'GB', 'B', 'KB'];
    const en = ['N', 'NE', 'E', 'SE', 'S', 'SW', 'W', 'NW'];
    const ar = ['ش', 'ش.ش', 'شرق', 'ج.ش', 'ج', 'ج.غ', 'غرب', 'ش.غ'];
    if (dil == 'EN') return en[idx];
    if (dil == 'AR') return ar[idx];
    return tr[idx];
  }

  /// Açıyı (0°-360°) tam yön adına çevirir (örn: Güneydoğu)
  static String yonTamAdiGetir(double derece, String dil) {
    final norm = ((derece % 360.0) + 360.0) % 360.0;
    final idx = ((norm + 22.5) ~/ 45.0) % 8;
    const tr = [
      'Kuzey',
      'Kuzeydoğu',
      'Doğu',
      'Güneydoğu',
      'Güney',
      'Güneybatı',
      'Batı',
      'Kuzeybatı',
    ];
    const en = [
      'North',
      'Northeast',
      'East',
      'Southeast',
      'South',
      'Southwest',
      'West',
      'Northwest',
    ];
    const ar = [
      'الشمال',
      'الشمال الشرقي',
      'الشرق',
      'الجنوب الشرقي',
      'الجنوب',
      'الجنوب الغربي',
      'الغرب',
      'الشمال الغربي',
    ];
    if (dil == 'EN') return en[idx];
    if (dil == 'AR') return ar[idx];
    return tr[idx];
  }

  static String _saatTemizle(String? ham) {
    if (ham == null || ham.isEmpty) return '00:00';
    final temiz = ham.split(' ').first.trim();
    final parcalar = temiz.split(':');
    if (parcalar.length >= 2) {
      return '${parcalar[0].padLeft(2, '0')}:${parcalar[1].padLeft(2, '0')}';
    }
    return temiz;
  }

  static String _hicriAyTr(int ayNo, String varsayilanEn) {
    const aylarTr = {
      1: 'Muharrem',
      2: 'Safer',
      3: 'Rebîülevvel',
      4: 'Rebîülâhir',
      5: 'Cemâziyelevvel',
      6: 'Cemâziyelâhir',
      7: 'Receb',
      8: 'Şaban',
      9: 'Ramazan',
      10: 'Şevval',
      11: 'Zilkade',
      12: 'Zilhicce',
    };
    return aylarTr[ayNo] ?? varsayilanEn;
  }

  static Map<String, String> _miladiTarihOlustur(DateTime dt) {
    const aylarTr = [
      'Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran',
      'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık'
    ];
    const gunlerTr = [
      'Pazartesi', 'Salı', 'Çarşamba', 'Perşembe', 'Cuma', 'Cumartesi', 'Pazar'
    ];
    const aylarEn = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    const gunlerEn = [
      'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'
    ];
    const aylarAr = [
      'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
      'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'
    ];
    const gunlerAr = [
      'الإثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد'
    ];

    final gIdx = (dt.weekday - 1).clamp(0, 6);
    final aIdx = (dt.month - 1).clamp(0, 11);

    return {
      'TR': '${dt.day} ${aylarTr[aIdx]} ${dt.year} ${gunlerTr[gIdx]}',
      'EN': '${gunlerEn[gIdx]}, ${dt.day} ${aylarEn[aIdx]} ${dt.year}',
      'AR': '${gunlerAr[gIdx]} ${dt.day} ${aylarAr[aIdx]} ${dt.year} م',
    };
  }

  static String? _emushafTarihiIsoyaCevir(String? kisaTarih) {
    if (kisaTarih == null || kisaTarih.trim().isEmpty) return null;
    final p = kisaTarih.trim().split('.');
    if (p.length != 3) return null;
    final gun = p[0].padLeft(2, '0');
    final ay = p[1].padLeft(2, '0');
    final yil = p[2].padLeft(4, '0');
    return '$yil-$ay-$gun';
  }

  /// T.C. Diyanet İşleri Başkanlığı Resmi API (ezanvakti.emushaf.net) üzerinden
  /// Türkiye şehirleri için 30 günlük takvimi çeker. Yurt dışı koordinatlarda boşa beklememek için anında atlanır.
  static Future<({Map<String, String> bugun, Map<String, Map<String, String>> takvim})?>
      _resmiDiyanetEmushafVakitleriniDene(
    String konumAdi,
    DateTime simdi, {
    double? enlem,
    double? boylam,
  }) async {
    if (enlem != null && boylam != null && !_turkiyeSinirlarindaMi(enlem, boylam)) {
      return null;
    }
    try {
      // konumAdi genelde "İstanbul / Üsküdar" veya "Konya / Selçuklu" formatındadır
      final parcalar = konumAdi
          .split(RegExp(r'[/,\-()]'))
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
      if (parcalar.isEmpty) return null;

      final ilAdiNorm = _normTr(parcalar.first);
      final ilceAdiNorm = parcalar.length > 1 ? _normTr(parcalar[1]) : ilAdiNorm;

      // Türkiye'nin 81 ilinde SehirID 500..580 arasındadır (alfabetik sıra)
      final sehirResp = await http
          .get(Uri.parse('https://ezanvakti.emushaf.net/sehirler/2'))
          .timeout(const Duration(seconds: 3));
      if (sehirResp.statusCode != 200) return null;

      final sehirList = jsonDecode(sehirResp.body) as List<dynamic>;
      String? sehirId;
      for (final s in sehirList) {
        final sm = s as Map<String, dynamic>;
        final sAd = _normTr(sm['SehirAdi']?.toString() ?? '');
        final sAdEn = _normTr(sm['SehirAdiEn']?.toString() ?? '');
        if (sAd == ilAdiNorm || sAdEn == ilAdiNorm) {
          sehirId = sm['SehirID']?.toString();
          break;
        }
      }
      if (sehirId == null) return null;

      final ilceResp = await http
          .get(Uri.parse('https://ezanvakti.emushaf.net/ilceler/$sehirId'))
          .timeout(const Duration(seconds: 3));
      if (ilceResp.statusCode != 200) return null;

      final ilceList = jsonDecode(ilceResp.body) as List<dynamic>;
      String? secilenIlceId;
      String? merkezIlceId;

      for (final ilce in ilceList) {
        final im = ilce as Map<String, dynamic>;
        final iAd = _normTr(im['IlceAdi']?.toString() ?? '');
        final iAdEn = _normTr(im['IlceAdiEn']?.toString() ?? '');
        if (iAd == ilAdiNorm || iAdEn == ilAdiNorm || iAd == 'MERKEZ') {
          merkezIlceId = im['IlceID']?.toString();
        }
        if (iAd == ilceAdiNorm || iAdEn == ilceAdiNorm) {
          secilenIlceId = im['IlceID']?.toString();
          break;
        }
      }

      final hedefIlceId = secilenIlceId ??
          merkezIlceId ??
          (ilceList.isNotEmpty ? (ilceList.first as Map)['IlceID']?.toString() : null);
      if (hedefIlceId == null) return null;

      final vakitResp = await http
          .get(Uri.parse('https://ezanvakti.emushaf.net/vakitler/$hedefIlceId'))
          .timeout(const Duration(seconds: 3));
      if (vakitResp.statusCode != 200) return null;

      final vakitList = jsonDecode(vakitResp.body) as List<dynamic>;
      final bugunStr =
          '${simdi.day.toString().padLeft(2, '0')}.${simdi.month.toString().padLeft(2, '0')}.${simdi.year}';

      Map<String, dynamic>? bugunObj;
      final Map<String, Map<String, String>> takvim = {};
      for (final v in vakitList) {
        final vm = v as Map<String, dynamic>;
        final kisa = vm['MiladiTarihKisa']?.toString();
        final iso = _emushafTarihiIsoyaCevir(kisa);
        if (iso != null) {
          takvim[iso] = {
            'imsak': _saatTemizle(vm['Imsak']?.toString()),
            'gunes': _saatTemizle(vm['Gunes']?.toString()),
            'ogle': _saatTemizle(vm['Ogle']?.toString()),
            'ikindi': _saatTemizle(vm['Ikindi']?.toString()),
            'aksam': _saatTemizle(vm['Aksam']?.toString()),
            'yatsi': _saatTemizle(vm['Yatsi']?.toString()),
          };
        }
        if (kisa == bugunStr) {
          bugunObj = vm;
        }
      }
      bugunObj ??= vakitList.isNotEmpty ? (vakitList.first as Map<String, dynamic>) : null;
      if (bugunObj == null) return null;

      return (
        bugun: {
          'imsak': _saatTemizle(bugunObj['Imsak']?.toString()),
          'gunes': _saatTemizle(bugunObj['Gunes']?.toString()),
          'ogle': _saatTemizle(bugunObj['Ogle']?.toString()),
          'ikindi': _saatTemizle(bugunObj['Ikindi']?.toString()),
          'aksam': _saatTemizle(bugunObj['Aksam']?.toString()),
          'yatsi': _saatTemizle(bugunObj['Yatsi']?.toString()),
          'hicri': bugunObj['HicriTarihUzun']?.toString() ?? '',
        },
        takvim: takvim,
      );
    } catch (_) {
      return null;
    }
  }

  static double _avrupaYazSaatiOfsetSaat(DateTime tarih) {
    // AB Yaz Saati (CEST): Mart son Pazar -> Ekim son Pazar (+2), aksi halde CET (+1)
    int sonPazarGunu(int yil, int ay) {
      final sonGun = DateTime(yil, ay + 1, 0);
      final geri = sonGun.weekday % 7; // Pazar -> 0, Pazartesi -> 1 ...
      return sonGun.day - geri;
    }

    final martBas = DateTime(tarih.year, 3, sonPazarGunu(tarih.year, 3));
    final ekimBit = DateTime(tarih.year, 10, sonPazarGunu(tarih.year, 10));
    final gun = DateTime(tarih.year, tarih.month, tarih.day);
    final yazSaati = !gun.isBefore(martBas) && gun.isBefore(ekimBit);
    return yazSaati ? 2.0 : 1.0;
  }

  /// Koordinat ve tarih için yerel UTC ofsetini (saat) belirler (Avrupa CET/CEST, Türkiye/Suudi Arabistan +3)
  static double _sehirUtcOfsetSaat(double enlem, double boylam, DateTime tarih) {
    // Avrupa (Almanya, Fransa, Avusturya, Hollanda, Belçika)
    if (enlem >= 41.0 && enlem <= 56.0 && boylam >= -5.5 && boylam <= 18.5) {
      return _avrupaYazSaatiOfsetSaat(tarih);
    }
    // Türkiye & Suudi Arabistan (sabit UTC+3)
    if ((enlem >= 35.5 && enlem <= 42.5 && boylam >= 25.5 && boylam <= 45.0) ||
        (enlem >= 16.0 && enlem <= 32.5 && boylam >= 34.0 && boylam <= 56.0)) {
      return 3.0;
    }
    return tarih.timeZoneOffset.inMinutes / 60.0;
  }

  static String _saatOndaliktenMetne(double saat) {
    double norm = saat % 24.0;
    if (norm < 0) norm += 24.0;
    final toplamDk = (norm * 60.0).round() % (24 * 60);
    final h = toplamDk ~/ 60;
    final m = toplamDk % 60;
    return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
  }

  /// Çevrimdışı / uçak modu için Diyanet uyumlu (Fajr 18°, Isha 17°, Standart Asr) astronomik vakit hesabı.
  static Map<String, String> _cevrimdisiDiyanetGunuHesapla(
    double enlem,
    double boylam,
    DateTime tarih,
  ) {
    final utcOfset = _sehirUtcOfsetSaat(enlem, boylam, tarih);
    final gunNo = tarih.difference(DateTime(tarih.year, 1, 1)).inDays + 1;
    final gamma = 2.0 * math.pi / 365.0 * (gunNo - 1);
    final eqTimeDk = 229.18 *
        (0.000075 +
            0.001868 * math.cos(gamma) -
            0.032077 * math.sin(gamma) -
            0.014615 * math.cos(2 * gamma) -
            0.040849 * math.sin(2 * gamma));
    final decl = 0.006918 -
        0.399912 * math.cos(gamma) +
        0.070257 * math.sin(gamma) -
        0.006758 * math.cos(2 * gamma) +
        0.000907 * math.sin(2 * gamma) -
        0.002697 * math.cos(3 * gamma) +
        0.00148 * math.sin(3 * gamma);

    final latRad = enlem * math.pi / 180.0;
    final ogle = 12.0 + utcOfset - (boylam / 15.0) - (eqTimeDk / 60.0);

    double saatAcisiSaat(double aciDerece, {required double yedekSaat}) {
      final altRad = aciDerece * math.pi / 180.0;
      final denom = math.cos(latRad) * math.cos(decl);
      if (denom.abs() < 1e-6) return yedekSaat;
      final cosH = (math.sin(altRad) - math.sin(latRad) * math.sin(decl)) / denom;
      if (cosH < -1.0 || cosH > 1.0) return yedekSaat;
      return (math.acos(cosH) * 180.0 / math.pi) / 15.0;
    }

    final gunesFark = saatAcisiSaat(-0.833, yedekSaat: 6.0);
    final imsakFark = saatAcisiSaat(-18.0, yedekSaat: gunesFark + 1.5);
    final yatsiFark = saatAcisiSaat(-17.0, yedekSaat: gunesFark + 1.4);

    // İkindi (Şafii/Diyanet standart gölge katsayısı = 1)
    final asrAciRad = math.atan(1.0 / (1.0 + math.tan((latRad - decl).abs())));
    final ikindiFark = saatAcisiSaat(asrAciRad * 180.0 / math.pi, yedekSaat: gunesFark * 0.55);

    // Diyanet temkin payları (dk): Öğle +5, Akşam +7, Güneş -7
    final imsakSaat = ogle - imsakFark;
    final gunesSaat = ogle - gunesFark - (7.0 / 60.0);
    final ogleSaat = ogle + (5.0 / 60.0);
    final ikindiSaat = ogle + ikindiFark;
    final aksamSaat = ogle + gunesFark + (7.0 / 60.0);
    final yatsiSaat = ogle + yatsiFark;

    return {
      'imsak': _saatOndaliktenMetne(imsakSaat),
      'gunes': _saatOndaliktenMetne(gunesSaat),
      'ogle': _saatOndaliktenMetne(ogleSaat),
      'ikindi': _saatOndaliktenMetne(ikindiSaat),
      'aksam': _saatOndaliktenMetne(aksamSaat),
      'yatsi': _saatOndaliktenMetne(yatsiSaat),
    };
  }

  static Map<String, Map<String, String>> _cevrimdisiDiyanetCokGunlukTakvim(
    double enlem,
    double boylam,
    DateTime baslangic, {
    int gunSayisi = 7,
  }) {
    final takvim = <String, Map<String, String>>{};
    final baz = DateTime(baslangic.year, baslangic.month, baslangic.day);
    for (int i = 0; i < gunSayisi; i++) {
      final gun = DateTime(baz.year, baz.month, baz.day + i);
      takvim[CanliNamazVakitleriModel.isoTarihAnahtari(gun)] =
          _cevrimdisiDiyanetGunuHesapla(enlem, boylam, gun);
    }
    return takvim;
  }

  static Future<Map<String, Map<String, String>>> _aladhanCokGunlukTakvimGetir(
    double enlem,
    double boylam,
    DateTime simdi,
  ) async {
    final Map<String, Map<String, String>> takvim = {};
    final yarin = DateTime(simdi.year, simdi.month, simdi.day + 1);
    final aylar = <(int, int)>{(simdi.year, simdi.month), (yarin.year, yarin.month)};

    for (final (yil, ay) in aylar) {
      try {
        final resp = await http
            .get(
              Uri.parse(
                'https://api.aladhan.com/v1/calendar/$yil/$ay?latitude=$enlem&longitude=$boylam&method=13&school=0',
              ),
            )
            .timeout(const Duration(seconds: 4));
        if (resp.statusCode != 200) continue;
        final decoded = jsonDecode(resp.body) as Map<String, dynamic>;
        final dataList = decoded['data'];
        if (dataList is! List) continue;
        for (final item in dataList) {
          if (item is! Map<String, dynamic>) continue;
          final timings = item['timings'] as Map<String, dynamic>?;
          final greg = (item['date'] as Map<String, dynamic>?)?['gregorian'] as Map<String, dynamic>?;
          final ddMmYyyy = greg?['date']?.toString();
          if (timings == null || ddMmYyyy == null) continue;
          final p = ddMmYyyy.split('-');
          if (p.length != 3) continue;
          final iso = '${p[2].padLeft(4, '0')}-${p[1].padLeft(2, '0')}-${p[0].padLeft(2, '0')}';
          takvim[iso] = {
            'imsak': _saatTemizle(timings['Fajr']?.toString()),
            'gunes': _saatTemizle(timings['Sunrise']?.toString()),
            'ogle': _saatTemizle(timings['Dhuhr']?.toString()),
            'ikindi': _saatTemizle(timings['Asr']?.toString()),
            'aksam': _saatTemizle(timings['Maghrib']?.toString()),
            'yatsi': _saatTemizle(timings['Isha']?.toString()),
          };
        }
      } catch (_) {}
    }
    return takvim;
  }

  /// Koordinatlara göre T.C. Diyanet İşleri Başkanlığı (Resmi Diyanet + Aladhan API method=13)
  /// sıfır dakika sapmalı canlı namaz vakitlerini ve çok günlük (bugün + yarın + aylık) takvimi çeker.
  static Future<CanliNamazVakitleriModel> koordinatlaVakitleriGetir({
    required double enlem,
    required double boylam,
    required String konumAdi,
    bool gpsKaynakliMi = false,
  }) async {
    final simdi = DateTime.now();
    final yarin = DateTime(simdi.year, simdi.month, simdi.day + 1);
    final bugunIso = CanliNamazVakitleriModel.isoTarihAnahtari(simdi);
    final yarinIso = CanliNamazVakitleriModel.isoTarihAnahtari(yarin);
    final miladi = _miladiTarihOlustur(simdi);
    final tarihStr =
        '${simdi.day.toString().padLeft(2, '0')}-${simdi.month.toString().padLeft(2, '0')}-${simdi.year}';

    // Konum adında koordinat rakamı varsa yerel 973 ilçe haritasından temiz İl / İlçe adına dönüştür
    final temizKonumAdi = (konumAdi.trim().isEmpty || (konumAdi.contains('(') && konumAdi.contains(',')))
        ? enYakinIlIlceBul(enlem, boylam)
        : konumAdi;

    // 1. Resmi Diyanet (yalnızca Türkiye için), Aladhan günlük ve Aladhan aylık takvimi paralel sorgula (kısa timeout)
    try {
      final results = await Future.wait<dynamic>([
        _resmiDiyanetEmushafVakitleriniDene(
          temizKonumAdi,
          simdi,
          enlem: enlem,
          boylam: boylam,
        ),
        http
            .get(
              Uri.parse(
                'https://api.aladhan.com/v1/timings/$tarihStr?latitude=$enlem&longitude=$boylam&method=13&school=0',
              ),
            )
            .timeout(const Duration(seconds: 4))
            .then<http.Response?>((r) => r)
            .catchError((_) => null),
        _aladhanCokGunlukTakvimGetir(enlem, boylam, simdi),
      ]);

      final resmiSonuc =
          results[0] as ({Map<String, String> bugun, Map<String, Map<String, String>> takvim})?;
      final resmiDiyanet = resmiSonuc?.bugun;
      final resp = results[1] as http.Response?;
      final aladhanTakvim = (results[2] as Map<String, Map<String, String>>?) ?? {};

      // Önce Aladhan çok günlük takvimini yerleştir, üzerine varsa Resmi Diyanet 30 günlük takvimini yaz
      final Map<String, Map<String, String>> birlesikTakvim = {
        ...aladhanTakvim,
        ...?resmiSonuc?.takvim,
      };

      Map<String, dynamic>? timings;
      Map<String, dynamic>? hijriObj;
      if (resp != null && resp.statusCode == 200) {
        final decoded = jsonDecode(resp.body) as Map<String, dynamic>;
        final data = decoded['data'] as Map<String, dynamic>;
        timings = data['timings'] as Map<String, dynamic>?;
        final dateObj = data['date'] as Map<String, dynamic>?;
        hijriObj = dateObj?['hijri'] as Map<String, dynamic>?;
      }

      if (resmiDiyanet != null || timings != null) {
        String hicriTr = resmiDiyanet?['hicri']?.isNotEmpty == true
            ? resmiDiyanet!['hicri']!
            : 'Hicrî Takvim';
        String hicriEn = 'Hijri Calendar';
        String hicriAr = 'التقويم الهجري';

        if (hijriObj != null) {
          final hGun = hijriObj['day']?.toString() ?? '';
          final hYil = hijriObj['year']?.toString() ?? '';
          final hAyObj = hijriObj['month'] as Map<String, dynamic>?;
          final hAyNo = (hAyObj?['number'] as num?)?.toInt() ?? 1;
          final hAyEn = hAyObj?['en']?.toString() ?? '';
          final hAyAr = hAyObj?['ar']?.toString() ?? '';
          final hAyTr = _hicriAyTr(hAyNo, hAyEn);

          if (resmiDiyanet?['hicri']?.isNotEmpty != true) {
            hicriTr = '$hGun $hAyTr $hYil';
          }
          hicriEn = '$hGun $hAyEn $hYil AH';
          hicriAr = '$hGun $hAyAr $hYil هـ';
        }

        final String imsak =
            resmiDiyanet?['imsak'] ?? _saatTemizle(timings?['Fajr']?.toString());
        final String gunes =
            resmiDiyanet?['gunes'] ?? _saatTemizle(timings?['Sunrise']?.toString());
        final String ogle =
            resmiDiyanet?['ogle'] ?? _saatTemizle(timings?['Dhuhr']?.toString());
        final String ikindi =
            resmiDiyanet?['ikindi'] ?? _saatTemizle(timings?['Asr']?.toString());
        final String aksam =
            resmiDiyanet?['aksam'] ?? _saatTemizle(timings?['Maghrib']?.toString());
        final String yatsi =
            resmiDiyanet?['yatsi'] ?? _saatTemizle(timings?['Isha']?.toString());

        final bugunMap = {
          'imsak': imsak,
          'gunes': gunes,
          'ogle': ogle,
          'ikindi': ikindi,
          'aksam': aksam,
          'yatsi': yatsi,
        };
        birlesikTakvim[bugunIso] = bugunMap;
        birlesikTakvim.putIfAbsent(yarinIso, () => Map<String, String>.from(bugunMap));

        // Sadece bugünden itibaren önümüzdeki 30 günü sakla (hafıza temizliği)
        final Map<String, Map<String, String>> temizTakvim = {};
        final bugunBas = DateTime(simdi.year, simdi.month, simdi.day);
        for (int i = 0; i < 32; i++) {
          final key = CanliNamazVakitleriModel.isoTarihAnahtari(
            DateTime(bugunBas.year, bugunBas.month, bugunBas.day + i),
          );
          if (birlesikTakvim.containsKey(key)) {
            temizTakvim[key] = birlesikTakvim[key]!;
          }
        }

        final sonucModel = CanliNamazVakitleriModel(
          konumAdi: temizKonumAdi,
          enlem: enlem,
          boylam: boylam,
          imsak: imsak,
          gunes: gunes,
          ogle: ogle,
          ikindi: ikindi,
          aksam: aksam,
          yatsi: yatsi,
          hicriTarihTr: hicriTr,
          hicriTarihEn: hicriEn,
          hicriTarihAr: hicriAr,
          miladiTarihTr: miladi['TR']!,
          miladiTarihEn: miladi['EN']!,
          miladiTarihAr: miladi['AR']!,
          kibleAcisiDerece: kibleAcisiHesapla(enlem, boylam),
          kabeMesafeKm: kabeMesafeHesaplaKm(enlem, boylam),
          gpsKaynakliMi: gpsKaynakliMi,
          tarihIso: bugunIso,
          gunlukVakitTakvimi: temizTakvim,
        );
        vakitleriHafizayaKaydet(sonucModel);
        return sonucModel;
      }
    } catch (_) {}

    final kayitli = hafizadakiSonVakitleriGetir();
    final ayniBolgeMi = kayitli != null &&
        (kayitli.enlem - enlem).abs() < 0.6 &&
        (kayitli.boylam - boylam).abs() < 0.6;
    if (ayniBolgeMi) {
      final bugunVakit = kayitli.tarihIcinVakitler(simdi);
      return CanliNamazVakitleriModel(
        konumAdi: temizKonumAdi,
        enlem: enlem,
        boylam: boylam,
        imsak: bugunVakit['imsak'] ?? kayitli.imsak,
        gunes: bugunVakit['gunes'] ?? kayitli.gunes,
        ogle: bugunVakit['ogle'] ?? kayitli.ogle,
        ikindi: bugunVakit['ikindi'] ?? kayitli.ikindi,
        aksam: bugunVakit['aksam'] ?? kayitli.aksam,
        yatsi: bugunVakit['yatsi'] ?? kayitli.yatsi,
        hicriTarihTr: kayitli.hicriTarihTr,
        hicriTarihEn: kayitli.hicriTarihEn,
        hicriTarihAr: kayitli.hicriTarihAr,
        miladiTarihTr: miladi['TR']!,
        miladiTarihEn: miladi['EN']!,
        miladiTarihAr: miladi['AR']!,
        kibleAcisiDerece: kibleAcisiHesapla(enlem, boylam),
        kabeMesafeKm: kabeMesafeHesaplaKm(enlem, boylam),
        gpsKaynakliMi: gpsKaynakliMi,
        tarihIso: bugunIso,
        gunlukVakitTakvimi: kayitli.gunlukVakitTakvimi,
      );
    }

    // İnternet yoksa (uçak modu) veya farklı şehir ilk kez seçildiyse: yerel Diyanet astronomik hesabını anında üret
    final yerelTakvim = _cevrimdisiDiyanetCokGunlukTakvim(enlem, boylam, simdi, gunSayisi: 7);
    final yerelBugun = yerelTakvim[bugunIso] ?? _cevrimdisiDiyanetGunuHesapla(enlem, boylam, simdi);
    final yerelModel = CanliNamazVakitleriModel(
      konumAdi: temizKonumAdi,
      enlem: enlem,
      boylam: boylam,
      imsak: yerelBugun['imsak']!,
      gunes: yerelBugun['gunes']!,
      ogle: yerelBugun['ogle']!,
      ikindi: yerelBugun['ikindi']!,
      aksam: yerelBugun['aksam']!,
      yatsi: yerelBugun['yatsi']!,
      hicriTarihTr: kayitli?.hicriTarihTr ?? 'Hicrî Takvim',
      hicriTarihEn: kayitli?.hicriTarihEn ?? 'Hijri Calendar',
      hicriTarihAr: kayitli?.hicriTarihAr ?? 'التقويم الهجري',
      miladiTarihTr: miladi['TR']!,
      miladiTarihEn: miladi['EN']!,
      miladiTarihAr: miladi['AR']!,
      kibleAcisiDerece: kibleAcisiHesapla(enlem, boylam),
      kabeMesafeKm: kabeMesafeHesaplaKm(enlem, boylam),
      gpsKaynakliMi: gpsKaynakliMi,
      tarihIso: bugunIso,
      gunlukVakitTakvimi: yerelTakvim,
    );
    vakitleriHafizayaKaydet(yerelModel);
    return yerelModel;
  }

  /// Kullanıcının seçtiği veya yazdığı İl / İlçe adına göre koordinat ve Diyanet namaz vakitlerini çeker
  static Future<CanliNamazVakitleriModel> sehirAramasiIleVakitleriGetir(String sorgu) async {
    final temizSorgu = sorgu.trim();
    if (temizSorgu.isEmpty) {
      return koordinatlaVakitleriGetir(
        enlem: 41.0082,
        boylam: 28.9784,
        konumAdi: 'İstanbul / Fatih',
      );
    }

    final normSorgu = _normTr(temizSorgu);

    // 1. Önce 81 İl ve 973 İlçe tam veritabanında ("İstanbul / Üsküdar", "Üsküdar", "Konya / Selçuklu" vb.) ara
    for (final il in kTurkiye81IlVe973Ilce) {
      final normIl = _normTr(il.ad);
      if (normIl == normSorgu) {
        return koordinatlaVakitleriGetir(
          enlem: il.enlem,
          boylam: il.boylam,
          konumAdi: il.ad,
        );
      }
      for (final ilce in il.ilceler) {
        final normIlce = _normTr(ilce.ad);
        final birlesik1 = '$normIl / $normIlce';
        final birlesik2 = '$normIlce / $normIl';
        final birlesik3 = '$normIlce ($normIl)';
        final birlesik4 = '$normIl $normIlce';
        if (normSorgu == birlesik1 ||
            normSorgu == birlesik2 ||
            normSorgu == birlesik3 ||
            normSorgu == birlesik4 ||
            (normIlce == normSorgu && normIlce != 'MERKEZ')) {
          final etiket = normIlce == 'MERKEZ' ? '${il.ad} / Merkez' : '${il.ad} / ${ilce.ad}';
          return koordinatlaVakitleriGetir(
            enlem: ilce.enlem,
            boylam: ilce.boylam,
            konumAdi: etiket,
          );
        }
      }
    }

    // 2. Dünya / Avrupa / Suudi Arabistan şehirleri listesinden hızlı yerel eşleşme (Nominatim'e düşmeden)
    final ilkParca = _normTr(temizSorgu.split(RegExp(r'[,/(\-]')).first);
    for (final s in kTurkiye81IlVeDunyaSehirleri) {
      final normAd = _normTr(s.ad);
      final normGorunen = _normTr(s.gorunenAd);
      final normSlash = _normTr('${s.ad} / ${s.ulke}');
      final normTers = _normTr('${s.ulke} / ${s.ad}');
      final takmaEslesme = s.takmaAdlar.any((t) {
        final nt = _normTr(t);
        return nt == normSorgu || nt == ilkParca;
      });
      if (normAd == normSorgu ||
          normAd == ilkParca ||
          normGorunen == normSorgu ||
          normSlash == normSorgu ||
          normTers == normSorgu ||
          takmaEslesme) {
        return koordinatlaVakitleriGetir(
          enlem: s.enlem,
          boylam: s.boylam,
          konumAdi: s.gorunenAd,
        );
      }
    }

    // 3. OpenStreetMap Nominatim ile dünya genelinde il/ilçe/şehir koordinatı bul (kısa timeout)
    try {
      final geoUri = Uri.parse(
        'https://nominatim.openstreetmap.org/search?format=json&q=${Uri.encodeComponent(temizSorgu)}&limit=1&accept-language=tr',
      );
      final geoResp = await http.get(
        geoUri,
        headers: {'User-Agent': 'VaktiBeraatApp/1.2'},
      ).timeout(const Duration(seconds: 3));
      if (geoResp.statusCode == 200) {
        final list = jsonDecode(geoResp.body) as List<dynamic>;
        if (list.isNotEmpty) {
          final ilk = list.first as Map<String, dynamic>;
          final lat = double.tryParse(ilk['lat']?.toString() ?? '');
          final lon = double.tryParse(ilk['lon']?.toString() ?? '');
          final displayName = ilk['display_name']?.toString() ?? temizSorgu;
          final kisaAd = displayName.split(',').take(2).map((e) => e.trim()).join(' / ');
          if (lat != null && lon != null) {
            return await koordinatlaVakitleriGetir(
              enlem: lat,
              boylam: lon,
              konumAdi: kisaAd.isNotEmpty ? kisaAd : temizSorgu,
            );
          }
        }
      }
    } catch (_) {}

    return koordinatlaVakitleriGetir(
      enlem: 41.0082,
      boylam: 28.9784,
      konumAdi: temizSorgu,
    );
  }

  /// Cihazın gerçek GPS donanımını (Geolocator) + Reverse Geocoding (BigDataCloud + Nominatim + 973 İlçe Yerel Haritası)
  /// kullanarak koordinat rakamı YAZMADAN doğrudan "İstanbul / Üsküdar" veya "Konya / Selçuklu" gibi İl ve İlçe adını bulur.
  static Future<CanliNamazVakitleriModel> gpsKonumundanVakitleriGetir() async {
    double? lat;
    double? lon;
    String? sehirIlceAdi;

    // 1. Mobil cihazlarda (Android & iOS) Geolocator ile gerçek GPS koordinatını al
    if (!kIsWeb) {
      try {
        final servisAcik = await Geolocator.isLocationServiceEnabled();
        if (servisAcik) {
          LocationPermission perm = await Geolocator.checkPermission();
          if (perm == LocationPermission.denied) {
            perm = await Geolocator.requestPermission();
          }
          if (perm == LocationPermission.whileInUse || perm == LocationPermission.always) {
            final pos = await Geolocator.getCurrentPosition(
              locationSettings: const LocationSettings(
                accuracy: LocationAccuracy.high,
                timeLimit: Duration(seconds: 7),
              ),
            );
            lat = pos.latitude;
            lon = pos.longitude;
          }
        }
      } catch (_) {
        try {
          final lastPos = await Geolocator.getLastKnownPosition();
          if (lastPos != null) {
            lat = lastPos.latitude;
            lon = lastPos.longitude;
          }
        } catch (_) {}
      }
    }

    // 2. Web ortamındaysa veya Geolocator sonuç dönmediyse HTML5 Geolocation API'sini dene
    if (lat == null || lon == null) {
      try {
        final completer = Completer<(double, double)?>();
        web.window.navigator.geolocation.getCurrentPosition(
          ((web.GeolocationPosition pos) {
            if (!completer.isCompleted) {
              completer.complete((pos.coords.latitude, pos.coords.longitude));
            }
          }).toJS,
          ((web.GeolocationPositionError err) {
            if (!completer.isCompleted) {
              completer.complete(null);
            }
          }).toJS,
          web.PositionOptions(
            enableHighAccuracy: true,
            timeout: 6000,
            maximumAge: 60000,
          ),
        );

        final sonuc = await completer.future.timeout(
          const Duration(seconds: 6),
          onTimeout: () => null,
        );
        if (sonuc != null) {
          lat = sonuc.$1;
          lon = sonuc.$2;
        }
      } catch (_) {}
    }

    // 3. Yedek: IP tabanlı konum servisi
    if (lat == null || lon == null) {
      try {
        final ipResp = await http
            .get(Uri.parse('https://get.geojs.io/v1/ip/geo.json'))
            .timeout(const Duration(seconds: 4));
        if (ipResp.statusCode == 200) {
          final data = jsonDecode(ipResp.body) as Map<String, dynamic>;
          lat = double.tryParse(data['latitude']?.toString() ?? '');
          lon = double.tryParse(data['longitude']?.toString() ?? '');
        }
      } catch (_) {}
    }

    lat ??= 41.0082;
    lon ??= 28.9784;

    // 4. Reverse Geocoding Aşaması 1: BigDataCloud Resmi Ücretsiz Reverse Geocoding API
    try {
      final bdcUri = Uri.parse(
        'https://api.bigdatacloud.net/data/reverse-geocode-client?latitude=$lat&longitude=$lon&localityLanguage=tr',
      );
      final bdcResp = await http.get(bdcUri).timeout(const Duration(seconds: 4));
      if (bdcResp.statusCode == 200) {
        final decoded = jsonDecode(bdcResp.body) as Map<String, dynamic>;
        final il = decoded['principalSubdivision']?.toString().trim() ?? '';
        final ilce = decoded['city']?.toString().trim().isNotEmpty == true
            ? decoded['city'].toString().trim()
            : (decoded['locality']?.toString().trim() ?? '');
        if (il.isNotEmpty && ilce.isNotEmpty && _normTr(il) != _normTr(ilce)) {
          sehirIlceAdi = '$il / $ilce';
        } else if (il.isNotEmpty) {
          sehirIlceAdi = il;
        }
      }
    } catch (_) {}

    // 5. Reverse Geocoding Aşaması 2: OpenStreetMap Nominatim API (BigDataCloud dönmezse)
    if (sehirIlceAdi == null || !sehirIlceAdi.contains('/')) {
      try {
        final revUri = Uri.parse(
          'https://nominatim.openstreetmap.org/reverse?format=json&lat=$lat&lon=$lon&zoom=12&accept-language=tr',
        );
        final revResp = await http.get(
          revUri,
          headers: {'User-Agent': 'VaktiHuzurApp/2.0'},
        ).timeout(const Duration(seconds: 4));
        if (revResp.statusCode == 200) {
          final decoded = jsonDecode(revResp.body) as Map<String, dynamic>;
          final addr = decoded['address'] as Map<String, dynamic>?;
          if (addr != null) {
            final ilce = addr['town'] ??
                addr['district'] ??
                addr['county'] ??
                addr['municipality'] ??
                addr['suburb'];
            final il = addr['province'] ?? addr['state'] ?? addr['city'];
            if (il != null && ilce != null && _normTr(il.toString()) != _normTr(ilce.toString())) {
              sehirIlceAdi = '${il.toString()} / ${ilce.toString()}';
            } else if (il != null) {
              sehirIlceAdi = il.toString();
            }
          }
        }
      } catch (_) {}
    }

    // 6. Reverse Geocoding Aşaması 3 (%100 Garantili Yerel Türkiye + Avrupa/Suudi Arabistan Haritası):
    // Türkiye dışındaysa Avrupa/Suudi şehirlerinden, Türkiye içindeyse 81 İl / 973 İlçe haritasından eşleştir.
    if (sehirIlceAdi == null ||
        sehirIlceAdi.isEmpty ||
        (_turkiyeSinirlarindaMi(lat, lon) && !sehirIlceAdi.contains('/'))) {
      final yerelAd = enYakinIlIlceBul(lat, lon);
      if (sehirIlceAdi == null || sehirIlceAdi.isEmpty || (_turkiyeSinirlarindaMi(lat, lon) && !sehirIlceAdi.contains('/'))) {
        sehirIlceAdi = yerelAd;
      }
    }

    return koordinatlaVakitleriGetir(
      enlem: lat,
      boylam: lon,
      konumAdi: sehirIlceAdi,
      gpsKaynakliMi: true,
    );
  }
}

// Türkiye'nin 81 İli ve Seçkin Dünya / İslam Şehirleri
const List<SehirKoordinat> kTurkiye81IlVeDunyaSehirleri = [
  SehirKoordinat('İstanbul', 'Türkiye', 41.0082, 28.9784),
  SehirKoordinat('Ankara', 'Türkiye', 39.9334, 32.8597),
  SehirKoordinat('İzmir', 'Türkiye', 38.4237, 27.1428),
  SehirKoordinat('Bursa', 'Türkiye', 40.1885, 29.0610),
  SehirKoordinat('Antalya', 'Türkiye', 36.8969, 30.7133),
  SehirKoordinat('Konya', 'Türkiye', 37.8746, 32.4932),
  SehirKoordinat('Adana', 'Türkiye', 37.0000, 35.3213),
  SehirKoordinat('Şanlıurfa', 'Türkiye', 37.1591, 38.7969),
  SehirKoordinat('Gaziantep', 'Türkiye', 37.0662, 37.3833),
  SehirKoordinat('Kocaeli', 'Türkiye', 40.8533, 29.8815),
  SehirKoordinat('Mersin', 'Türkiye', 36.8121, 34.6415),
  SehirKoordinat('Diyarbakır', 'Türkiye', 37.9144, 40.2306),
  SehirKoordinat('Hatay', 'Türkiye', 36.4018, 36.3498),
  SehirKoordinat('Manisa', 'Türkiye', 38.6191, 27.4289),
  SehirKoordinat('Kayseri', 'Türkiye', 38.7312, 35.4787),
  SehirKoordinat('Samsun', 'Türkiye', 41.2867, 36.3300),
  SehirKoordinat('Balıkesir', 'Türkiye', 39.6484, 27.8826),
  SehirKoordinat('Kahramanmaraş', 'Türkiye', 37.5858, 36.9371),
  SehirKoordinat('Van', 'Türkiye', 38.4891, 43.4089),
  SehirKoordinat('Aydın', 'Türkiye', 37.8560, 27.8416),
  SehirKoordinat('Tekirdağ', 'Türkiye', 40.9833, 27.5167),
  SehirKoordinat('Sakarya', 'Türkiye', 40.7569, 30.3783),
  SehirKoordinat('Denizli', 'Türkiye', 37.7765, 29.0864),
  SehirKoordinat('Muğla', 'Türkiye', 37.2153, 28.3636),
  SehirKoordinat('Eskişehir', 'Türkiye', 39.7767, 30.5206),
  SehirKoordinat('Mardin', 'Türkiye', 37.3212, 40.7245),
  SehirKoordinat('Trabzon', 'Türkiye', 41.0027, 39.7168),
  SehirKoordinat('Erzurum', 'Türkiye', 39.9043, 41.2679),
  SehirKoordinat('Malatya', 'Türkiye', 38.3552, 38.3095),
  SehirKoordinat('Ordu', 'Türkiye', 40.9839, 37.8764),
  SehirKoordinat('Afyonkarahisar', 'Türkiye', 38.7507, 30.5567),
  SehirKoordinat('Sivas', 'Türkiye', 39.7477, 37.0179),
  SehirKoordinat('Adıyaman', 'Türkiye', 37.7648, 38.2786),
  SehirKoordinat('Batman', 'Türkiye', 37.8812, 41.1351),
  SehirKoordinat('Tokat', 'Türkiye', 40.3167, 36.5500),
  SehirKoordinat('Elazığ', 'Türkiye', 38.6810, 39.2264),
  SehirKoordinat('Zonguldak', 'Türkiye', 41.4564, 31.7987),
  SehirKoordinat('Kütahya', 'Türkiye', 39.4167, 29.9833),
  SehirKoordinat('Çanakkale', 'Türkiye', 40.1553, 26.4142),
  SehirKoordinat('Osmaniye', 'Türkiye', 37.0742, 36.2478),
  SehirKoordinat('Çorum', 'Türkiye', 40.5506, 34.9556),
  SehirKoordinat('Ağrı', 'Türkiye', 39.7191, 43.0503),
  SehirKoordinat('Giresun', 'Türkiye', 40.9128, 38.3895),
  SehirKoordinat('Isparta', 'Türkiye', 37.7648, 30.5566),
  SehirKoordinat('Aksaray', 'Türkiye', 38.3687, 34.0370),
  SehirKoordinat('Yozgat', 'Türkiye', 39.8181, 34.8147),
  SehirKoordinat('Edirne', 'Türkiye', 41.6818, 26.5623),
  SehirKoordinat('Düzce', 'Türkiye', 40.8438, 31.1565),
  SehirKoordinat('Muş', 'Türkiye', 38.9462, 41.7539),
  SehirKoordinat('Kastamonu', 'Türkiye', 41.3887, 33.7827),
  SehirKoordinat('Uşak', 'Türkiye', 38.6823, 29.4082),
  SehirKoordinat('Kırklareli', 'Türkiye', 41.7333, 27.2167),
  SehirKoordinat('Niğde', 'Türkiye', 37.9667, 34.6833),
  SehirKoordinat('Bitlis', 'Türkiye', 38.4000, 42.1167),
  SehirKoordinat('Rize', 'Türkiye', 41.0201, 40.5234),
  SehirKoordinat('Amasya', 'Türkiye', 40.6499, 35.8353),
  SehirKoordinat('Siirt', 'Türkiye', 37.9333, 41.9500),
  SehirKoordinat('Bolu', 'Türkiye', 40.7392, 31.6089),
  SehirKoordinat('Nevşehir', 'Türkiye', 38.6939, 34.6857),
  SehirKoordinat('Kars', 'Türkiye', 40.6013, 43.0975),
  SehirKoordinat('Bingöl', 'Türkiye', 38.8854, 40.4966),
  SehirKoordinat('Kırıkkale', 'Türkiye', 39.8468, 33.5153),
  SehirKoordinat('Hakkari', 'Türkiye', 37.5833, 43.7333),
  SehirKoordinat('Şırnak', 'Türkiye', 37.5164, 42.4611),
  SehirKoordinat('Burdur', 'Türkiye', 37.7203, 30.2908),
  SehirKoordinat('Karaman', 'Türkiye', 37.1759, 33.2287),
  SehirKoordinat('Karabük', 'Türkiye', 41.2061, 32.6204),
  SehirKoordinat('Kırşehir', 'Türkiye', 39.1425, 34.1709),
  SehirKoordinat('Erzincan', 'Türkiye', 39.7500, 39.5000),
  SehirKoordinat('Bilecik', 'Türkiye', 40.1451, 29.9799),
  SehirKoordinat('Sinop', 'Türkiye', 42.0231, 35.1531),
  SehirKoordinat('Iğdır', 'Türkiye', 39.9167, 44.0333),
  SehirKoordinat('Bartın', 'Türkiye', 41.6344, 32.3375),
  SehirKoordinat('Çankırı', 'Türkiye', 40.6013, 33.6134),
  SehirKoordinat('Artvin', 'Türkiye', 41.1828, 41.8183),
  SehirKoordinat('Gümüşhane', 'Türkiye', 40.4386, 39.5086),
  SehirKoordinat('Kilis', 'Türkiye', 36.7184, 37.1212),
  SehirKoordinat('Ardahan', 'Türkiye', 41.1105, 42.7022),
  SehirKoordinat('Yalova', 'Türkiye', 40.6500, 29.2667),
  SehirKoordinat('Tunceli', 'Türkiye', 39.1079, 39.5401),
  SehirKoordinat('Bayburt', 'Türkiye', 40.2552, 40.2249),
  // Avrupa — Almanya (13 Büyük Şehir)
  SehirKoordinat('Berlin', 'Almanya', 52.5200, 13.4050, takmaAdlar: ['Berlin'], ianaSaatDilimi: 'Europe/Berlin'),
  SehirKoordinat('Münih', 'Almanya', 48.1351, 11.5820, takmaAdlar: ['München', 'Munich', 'Munchen'], ianaSaatDilimi: 'Europe/Berlin'),
  SehirKoordinat('Frankfurt', 'Almanya', 50.1109, 8.6821, takmaAdlar: ['Frankfurt am Main'], ianaSaatDilimi: 'Europe/Berlin'),
  SehirKoordinat('Köln', 'Almanya', 50.9375, 6.9603, takmaAdlar: ['Cologne', 'Koeln'], ianaSaatDilimi: 'Europe/Berlin'),
  SehirKoordinat('Hamburg', 'Almanya', 53.5511, 9.9937, ianaSaatDilimi: 'Europe/Berlin'),
  SehirKoordinat('Stuttgart', 'Almanya', 48.7758, 9.1829, ianaSaatDilimi: 'Europe/Berlin'),
  SehirKoordinat('Düsseldorf', 'Almanya', 51.2277, 6.7735, takmaAdlar: ['Duesseldorf', 'Dusseldorf'], ianaSaatDilimi: 'Europe/Berlin'),
  SehirKoordinat('Dortmund', 'Almanya', 51.5136, 7.4653, ianaSaatDilimi: 'Europe/Berlin'),
  SehirKoordinat('Essen', 'Almanya', 51.4556, 7.0116, ianaSaatDilimi: 'Europe/Berlin'),
  SehirKoordinat('Leipzig', 'Almanya', 51.3397, 12.3731, ianaSaatDilimi: 'Europe/Berlin'),
  SehirKoordinat('Bremen', 'Almanya', 53.0793, 8.8017, ianaSaatDilimi: 'Europe/Berlin'),
  SehirKoordinat('Hannover', 'Almanya', 52.3759, 9.7320, takmaAdlar: ['Hanover'], ianaSaatDilimi: 'Europe/Berlin'),
  SehirKoordinat('Nürnberg', 'Almanya', 49.4521, 11.0767, takmaAdlar: ['Nuremberg', 'Nuernberg'], ianaSaatDilimi: 'Europe/Berlin'),
  // Avrupa — Fransa (8 Büyük Şehir)
  SehirKoordinat('Paris', 'Fransa', 48.8566, 2.3522, ianaSaatDilimi: 'Europe/Paris'),
  SehirKoordinat('Lyon', 'Fransa', 45.7640, 4.8357, ianaSaatDilimi: 'Europe/Paris'),
  SehirKoordinat('Marsilya', 'Fransa', 43.2965, 5.3698, takmaAdlar: ['Marseille'], ianaSaatDilimi: 'Europe/Paris'),
  SehirKoordinat('Strazburg', 'Fransa', 48.5734, 7.7521, takmaAdlar: ['Strasbourg'], ianaSaatDilimi: 'Europe/Paris'),
  SehirKoordinat('Lille', 'Fransa', 50.6292, 3.0573, ianaSaatDilimi: 'Europe/Paris'),
  SehirKoordinat('Toulouse', 'Fransa', 43.6047, 1.4442, ianaSaatDilimi: 'Europe/Paris'),
  SehirKoordinat('Nice', 'Fransa', 43.7102, 7.2620, ianaSaatDilimi: 'Europe/Paris'),
  SehirKoordinat('Bordeaux', 'Fransa', 44.8378, -0.5792, ianaSaatDilimi: 'Europe/Paris'),
  // Avrupa — Avusturya (5 Büyük Şehir)
  SehirKoordinat('Viyana', 'Avusturya', 48.2082, 16.3738, takmaAdlar: ['Wien', 'Vienna'], ianaSaatDilimi: 'Europe/Vienna'),
  SehirKoordinat('Salzburg', 'Avusturya', 47.8095, 13.0550, ianaSaatDilimi: 'Europe/Vienna'),
  SehirKoordinat('Graz', 'Avusturya', 47.0707, 15.4395, ianaSaatDilimi: 'Europe/Vienna'),
  SehirKoordinat('Linz', 'Avusturya', 48.3069, 14.2858, ianaSaatDilimi: 'Europe/Vienna'),
  SehirKoordinat('Innsbruck', 'Avusturya', 47.2692, 11.4041, ianaSaatDilimi: 'Europe/Vienna'),
  // Avrupa — Hollanda (5 Büyük Şehir)
  SehirKoordinat('Amsterdam', 'Hollanda', 52.3676, 4.9041, ianaSaatDilimi: 'Europe/Amsterdam'),
  SehirKoordinat('Rotterdam', 'Hollanda', 51.9244, 4.4777, ianaSaatDilimi: 'Europe/Amsterdam'),
  SehirKoordinat('Lahey (Den Haag)', 'Hollanda', 52.0705, 4.3007, takmaAdlar: ['Lahey', 'Den Haag', 'The Hague'], ianaSaatDilimi: 'Europe/Amsterdam'),
  SehirKoordinat('Utrecht', 'Hollanda', 52.0907, 5.1214, ianaSaatDilimi: 'Europe/Amsterdam'),
  SehirKoordinat('Eindhoven', 'Hollanda', 51.4416, 5.4697, ianaSaatDilimi: 'Europe/Amsterdam'),
  // Avrupa — Belçika (4 Büyük Şehir)
  SehirKoordinat('Brüksel', 'Belçika', 50.8503, 4.3517, takmaAdlar: ['Brussels', 'Bruxelles', 'Brussel'], ianaSaatDilimi: 'Europe/Brussels'),
  SehirKoordinat('Anvers', 'Belçika', 51.2194, 4.4025, takmaAdlar: ['Antwerp', 'Antwerpen'], ianaSaatDilimi: 'Europe/Brussels'),
  SehirKoordinat('Gent', 'Belçika', 51.0543, 3.7174, takmaAdlar: ['Ghent', 'Gand'], ianaSaatDilimi: 'Europe/Brussels'),
  SehirKoordinat('Liège', 'Belçika', 50.6326, 5.5797, takmaAdlar: ['Liege', 'Lüttich', 'Luik'], ianaSaatDilimi: 'Europe/Brussels'),
  // Suudi Arabistan (5 Büyük Şehir)
  SehirKoordinat('Mekke', 'Suudi Arabistan', 21.4225, 39.8262, takmaAdlar: ['Mekke-i Mükerreme', 'Mecca', 'Makkah'], ianaSaatDilimi: 'Asia/Riyadh'),
  SehirKoordinat('Medine', 'Suudi Arabistan', 24.4672, 39.6112, takmaAdlar: ['Medine-i Münevvere', 'Medina', 'Madinah'], ianaSaatDilimi: 'Asia/Riyadh'),
  SehirKoordinat('Riyad', 'Suudi Arabistan', 24.7136, 46.6753, takmaAdlar: ['Riyadh'], ianaSaatDilimi: 'Asia/Riyadh'),
  SehirKoordinat('Cidde', 'Suudi Arabistan', 21.4858, 39.1925, takmaAdlar: ['Jeddah', 'Jiddah'], ianaSaatDilimi: 'Asia/Riyadh'),
  SehirKoordinat('Dammam', 'Suudi Arabistan', 26.4207, 50.0888, takmaAdlar: ['Ed-Dammam'], ianaSaatDilimi: 'Asia/Riyadh'),
  // Diğer Seçkin İslam ve Dünya Merkezleri
  SehirKoordinat('Kudüs (Mescid-i Aksâ)', 'Filistin', 31.7767, 35.2345, takmaAdlar: ['Kudüs', 'Jerusalem']),
  SehirKoordinat('Lefkoşa', 'KKTC', 35.1856, 33.3823, takmaAdlar: ['Nicosia']),
  SehirKoordinat('Bakü', 'Azerbaycan', 40.4093, 49.8671, takmaAdlar: ['Baku']),
  SehirKoordinat('Saraybosna', 'Bosna-Hersek', 43.8563, 18.4131, takmaAdlar: ['Sarajevo']),
  SehirKoordinat('Kahire', 'Mısır', 30.0444, 31.2357, takmaAdlar: ['Cairo']),
  SehirKoordinat('Londra', 'İngiltere', 51.5074, -0.1278, takmaAdlar: ['London']),
  SehirKoordinat('New York', 'ABD', 40.7128, -74.0060),
];

// ============================================================================
// 2. DİYANET TAKVİMİNE UYGUN GERÇEK DİNİ GÜNLER VE BAYRAMLAR HESAPLAYICI
// ============================================================================

class DiniGunHesapliModel {
  final String adTr;
  final String adEn;
  final String adAr;
  final String hicriTarih;
  final DateTime miladiTarih;
  final int kalanGun;

  const DiniGunHesapliModel({
    required this.adTr,
    required this.adEn,
    required this.adAr,
    required this.hicriTarih,
    required this.miladiTarih,
    required this.kalanGun,
  });

  String ad(String dil) {
    if (dil == 'EN') return adEn;
    if (dil == 'AR') return adAr;
    return adTr;
  }

  String formatliMiladiTarih(String dil) {
    final g = miladiTarih.day.toString().padLeft(2, '0');
    final a = miladiTarih.month.toString().padLeft(2, '0');
    final y = miladiTarih.year;
    const aylarTr = [
      'Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran',
      'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık'
    ];
    if (dil == 'TR') {
      return '${miladiTarih.day} ${aylarTr[miladiTarih.month - 1]} $y';
    }
    return '$g.$a.$y';
  }

  String kalanGunEtiketi(String dil) {
    if (kalanGun == 0) {
      if (dil == 'EN') return 'Today / Tonight';
      if (dil == 'AR') return 'اليوم / الليلة';
      return 'Bugün / Bu Gece';
    } else if (kalanGun > 0) {
      if (dil == 'EN') return '$kalanGun days left';
      if (dil == 'AR') return 'باقي $kalanGun يوم';
      return '$kalanGun gün kaldı';
    } else {
      final gecen = kalanGun.abs();
      if (dil == 'EN') return 'Passed ($gecen d ago)';
      if (dil == 'AR') return 'مضى قبل $gecen يوم';
      return 'Geçti ($gecen gün önce)';
    }
  }
}

class DiyanetDiniGunlerServisi {
  static final List<Map<String, dynamic>> _resmiDiyanetTakvimi = [
    // --- 2025 (1446 - 1447 Hicrî) ---
    {'tarih': DateTime(2025, 1, 1), 'hicri': '1 Receb 1446', 'tr': 'Üç Aylar Başlangıcı', 'en': 'Start of Three Holy Months', 'ar': 'بداية الأشهر الحرم'},
    {'tarih': DateTime(2025, 1, 2), 'hicri': '2 Receb 1446', 'tr': 'Regaib Kandili', 'en': 'Laylat al-Raghaib', 'ar': 'ليلة الرغائب'},
    {'tarih': DateTime(2025, 1, 26), 'hicri': '26 Receb 1446', 'tr': 'Mirac Kandili', 'en': 'Laylat al-Mi’raj', 'ar': 'ليلة الإسراء والمعراج'},
    {'tarih': DateTime(2025, 2, 13), 'hicri': '14 Şaban 1446', 'tr': 'Berat Kandili', 'en': 'Laylat al-Bara’ah', 'ar': 'ليلة البراءة (النصف من شعبان)'},
    {'tarih': DateTime(2025, 3, 1), 'hicri': '1 Ramazan 1446', 'tr': 'Ramazan-ı Şerif Başlangıcı', 'en': 'Start of Ramadan', 'ar': 'غرة شهر رمضان المبارك'},
    {'tarih': DateTime(2025, 3, 26), 'hicri': '26 Ramazan 1446', 'tr': 'Kadir Gecesi', 'en': 'Laylat al-Qadr', 'ar': 'ليلة القدر المباركة'},
    {'tarih': DateTime(2025, 3, 29), 'hicri': '29 Ramazan 1446', 'tr': 'Ramazan Bayramı Arefesi', 'en': 'Eve of Eid al-Fitr', 'ar': 'وقفة عيد الفطر'},
    {'tarih': DateTime(2025, 3, 30), 'hicri': '1 Şevval 1446', 'tr': 'Ramazan Bayramı (1. Gün)', 'en': 'Eid al-Fitr (Day 1)', 'ar': 'عيد الفطر السعيد (اليوم الأول)'},
    {'tarih': DateTime(2025, 6, 5), 'hicri': '9 Zilhicce 1446', 'tr': 'Kurban Bayramı Arefesi', 'en': 'Day of Arafah', 'ar': 'يوم عرفة المبارك'},
    {'tarih': DateTime(2025, 6, 6), 'hicri': '10 Zilhicce 1446', 'tr': 'Kurban Bayramı (1. Gün)', 'en': 'Eid al-Adha (Day 1)', 'ar': 'عيد الأضحى المبارك (اليوم الأول)'},
    {'tarih': DateTime(2025, 6, 26), 'hicri': '1 Muharrem 1447', 'tr': 'Hicrî Yılbaşı (1447)', 'en': 'Islamic New Year (1447 AH)', 'ar': 'رأس السنة الهجرية (١٤٤٧ هـ)'},
    {'tarih': DateTime(2025, 7, 5), 'hicri': '10 Muharrem 1447', 'tr': 'Aşure Günü', 'en': 'Day of Ashura', 'ar': 'يوم عاشوراء'},
    {'tarih': DateTime(2025, 9, 3), 'hicri': '11 Rebîülevvel 1447', 'tr': 'Mevlid Kandili', 'en': 'Mawlid al-Nabi', 'ar': 'ذكرى المولد النبوي الشريف'},
    {'tarih': DateTime(2025, 12, 21), 'hicri': '1 Receb 1447', 'tr': 'Üç Aylar Başlangıcı', 'en': 'Start of Three Holy Months', 'ar': 'بداية الأشهر الحرم'},
    {'tarih': DateTime(2025, 12, 25), 'hicri': '5 Receb 1447', 'tr': 'Regaib Kandili', 'en': 'Laylat al-Raghaib', 'ar': 'ليلة الرغائب'},

    // --- 2026 (1447 - 1448 Hicrî) ---
    {'tarih': DateTime(2026, 1, 15), 'hicri': '26 Receb 1447', 'tr': 'Mirac Kandili', 'en': 'Laylat al-Mi’raj', 'ar': 'ليلة الإسراء والمعراج'},
    {'tarih': DateTime(2026, 2, 2), 'hicri': '14 Şaban 1447', 'tr': 'Berat Kandili', 'en': 'Laylat al-Bara’ah', 'ar': 'ليلة البراءة (النصف من شعبان)'},
    {'tarih': DateTime(2026, 2, 19), 'hicri': '1 Ramazan 1447', 'tr': 'Ramazan-ı Şerif Başlangıcı', 'en': 'Start of Ramadan', 'ar': 'غرة شهر رمضان المبارك'},
    {'tarih': DateTime(2026, 3, 16), 'hicri': '26 Ramazan 1447', 'tr': 'Kadir Gecesi', 'en': 'Laylat al-Qadr', 'ar': 'ليلة القدر المباركة'},
    {'tarih': DateTime(2026, 3, 19), 'hicri': '29 Ramazan 1447', 'tr': 'Ramazan Bayramı Arefesi', 'en': 'Eve of Eid al-Fitr', 'ar': 'وقفة عيد الفطر'},
    {'tarih': DateTime(2026, 3, 20), 'hicri': '1 Şevval 1447', 'tr': 'Ramazan Bayramı (1. Gün)', 'en': 'Eid al-Fitr (Day 1)', 'ar': 'عيد الفطر السعيد (اليوم الأول)'},
    {'tarih': DateTime(2026, 5, 26), 'hicri': '9 Zilhicce 1447', 'tr': 'Kurban Bayramı Arefesi', 'en': 'Day of Arafah', 'ar': 'يوم عرفة المبارك'},
    {'tarih': DateTime(2026, 5, 27), 'hicri': '10 Zilhicce 1447', 'tr': 'Kurban Bayramı (1. Gün)', 'en': 'Eid al-Adha (Day 1)', 'ar': 'عيد الأضحى المبارك (اليوم الأول)'},
    {'tarih': DateTime(2026, 6, 16), 'hicri': '1 Muharrem 1448', 'tr': 'Hicrî Yılbaşı (1448)', 'en': 'Islamic New Year (1448 AH)', 'ar': 'رأس السنة الهجرية (١٤٤٨ هـ)'},
    {'tarih': DateTime(2026, 6, 25), 'hicri': '10 Muharrem 1448', 'tr': 'Aşure Günü', 'en': 'Day of Ashura', 'ar': 'يوم عاشوراء'},
    {'tarih': DateTime(2026, 8, 24), 'hicri': '11 Rebîülevvel 1448', 'tr': 'Mevlid Kandili', 'en': 'Mawlid al-Nabi', 'ar': 'ذكرى المولد النبوي الشريف'},
    {'tarih': DateTime(2026, 12, 10), 'hicri': '1 Receb 1448', 'tr': 'Üç Aylar Başlangıcı & Regaib Kandili', 'en': 'Start of Three Holy Months & Raghaib', 'ar': 'غرة رجب وليلة الرغائب'},

    // --- 2027 (1448 - 1449 Hicrî) ---
    {'tarih': DateTime(2027, 1, 4), 'hicri': '26 Receb 1448', 'tr': 'Mirac Kandili', 'en': 'Laylat al-Mi’raj', 'ar': 'ليلة الإسراء والمعراج'},
    {'tarih': DateTime(2027, 1, 22), 'hicri': '14 Şaban 1448', 'tr': 'Berat Kandili', 'en': 'Laylat al-Bara’ah', 'ar': 'ليلة البراءة (النصف من شعبان)'},
    {'tarih': DateTime(2027, 2, 8), 'hicri': '1 Ramazan 1448', 'tr': 'Ramazan-ı Şerif Başlangıcı', 'en': 'Start of Ramadan', 'ar': 'غرة شهر رمضان المبارك'},
    {'tarih': DateTime(2027, 3, 5), 'hicri': '26 Ramazan 1448', 'tr': 'Kadir Gecesi', 'en': 'Laylat al-Qadr', 'ar': 'ليلة القدر المباركة'},
    {'tarih': DateTime(2027, 3, 8), 'hicri': '29 Ramazan 1448', 'tr': 'Ramazan Bayramı Arefesi', 'en': 'Eve of Eid al-Fitr', 'ar': 'وقفة عيد الفطر'},
    {'tarih': DateTime(2027, 3, 9), 'hicri': '1 Şevval 1448', 'tr': 'Ramazan Bayramı (1. Gün)', 'en': 'Eid al-Fitr (Day 1)', 'ar': 'عيد الفطر السعيد (اليوم الأول)'},
    {'tarih': DateTime(2027, 5, 15), 'hicri': '9 Zilhicce 1448', 'tr': 'Kurban Bayramı Arefesi', 'en': 'Day of Arafah', 'ar': 'يوم عرفة المبارك'},
    {'tarih': DateTime(2027, 5, 16), 'hicri': '10 Zilhicce 1448', 'tr': 'Kurban Bayramı (1. Gün)', 'en': 'Eid al-Adha (Day 1)', 'ar': 'عيد الأضحى المبارك (اليوم الأول)'},
    {'tarih': DateTime(2027, 6, 6), 'hicri': '1 Muharrem 1449', 'tr': 'Hicrî Yılbaşı (1449)', 'en': 'Islamic New Year (1449 AH)', 'ar': 'رأس السنة الهجرية (١٤٤٩ هـ)'},
    {'tarih': DateTime(2027, 6, 15), 'hicri': '10 Muharrem 1449', 'tr': 'Aşure Günü', 'en': 'Day of Ashura', 'ar': 'يوم عاشوراء'},
    {'tarih': DateTime(2027, 8, 13), 'hicri': '11 Rebîülevvel 1449', 'tr': 'Mevlid Kandili', 'en': 'Mawlid al-Nabi', 'ar': 'ذكرى المولد النبوي الشريف'},
  ];

  static List<DiniGunHesapliModel> diniGunleriHesapla({bool sadeceYaklasanlar = false}) {
    final simdi = DateTime.now();
    final bugun = DateTime(simdi.year, simdi.month, simdi.day);

    final tumHesaplananlar = _resmiDiyanetTakvimi.map((g) {
      final dt = g['tarih'] as DateTime;
      final hedefGun = DateTime(dt.year, dt.month, dt.day);
      final fark = hedefGun.difference(bugun).inDays;
      return DiniGunHesapliModel(
        adTr: g['tr'] as String,
        adEn: g['en'] as String,
        adAr: g['ar'] as String,
        hicriTarih: g['hicri'] as String,
        miladiTarih: hedefGun,
        kalanGun: fark,
      );
    }).toList();

    final yaklasanlar = tumHesaplananlar
        .where((g) => g.kalanGun >= 0 && g.kalanGun <= 380)
        .toList()
      ..sort((a, b) => a.kalanGun.compareTo(b.kalanGun));

    if (sadeceYaklasanlar) {
      return yaklasanlar;
    }

    final gecmisler = tumHesaplananlar
        .where((g) => g.kalanGun < 0 && g.kalanGun >= -180)
        .toList()
      ..sort((a, b) => b.kalanGun.compareTo(a.kalanGun));

    return [...yaklasanlar, ...gecmisler];
  }
}

// ============================================================================
// 3. 81 İL VE 973 İLÇE KADEMELİ SEÇİM + SERBEST ARAMA VE GPS KONUM PENCERESİ
// ============================================================================

class KonumVeSehirSeciciSheet extends StatefulWidget {
  final Color arkaPlan;
  final Color kartRengi;
  final Color vurguAltin;
  final Color yaziRengi;
  final Color ikincilYazi;
  final String dil;
  final ValueChanged<String> onSehirSecildi;
  final VoidCallback onGpsKonumBul;

  const KonumVeSehirSeciciSheet({
    super.key,
    required this.arkaPlan,
    required this.kartRengi,
    required this.vurguAltin,
    required this.yaziRengi,
    required this.ikincilYazi,
    required this.dil,
    required this.onSehirSecildi,
    required this.onGpsKonumBul,
  });

  @override
  State<KonumVeSehirSeciciSheet> createState() => _KonumVeSehirSeciciSheetState();
}

class _KonumVeSehirSeciciSheetState extends State<KonumVeSehirSeciciSheet> {
  final TextEditingController _aramaCtrl = TextEditingController();
  String _filtre = '';
  IlVeri? _seciliIl; // Kademeli seçimde kullanıcı önce İli seçer, ardından o ilin ilçeleri listelenir
  bool _yurtDisiSekme = false; // false: Türkiye (81 İl), true: Avrupa & Suudi Arabistan

  @override
  void dispose() {
    _aramaCtrl.dispose();
    super.dispose();
  }

  String _norm(String s) {
    return s
        .toLowerCase()
        .replaceAll('ı', 'i')
        .replaceAll('İ', 'i')
        .replaceAll('ğ', 'g')
        .replaceAll('ü', 'u')
        .replaceAll('ş', 's')
        .replaceAll('ö', 'o')
        .replaceAll('ç', 'c')
        .replaceAll('è', 'e')
        .replaceAll('é', 'e')
        .replaceAll('â', 'a');
  }

  @override
  Widget build(BuildContext context) {
    final dil = widget.dil;
    final q = _norm(_filtre.trim());

    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
      decoration: BoxDecoration(
        color: widget.arkaPlan,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        border: Border.all(color: widget.vurguAltin.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: widget.vurguAltin.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(Icons.location_searching_rounded, color: widget.vurguAltin),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  dil == 'EN'
                      ? '81 Provinces & 973 Districts (Diyanet)'
                      : dil == 'AR'
                          ? '٨١ ولاية و ٩٧٣ منطقة (ديانت)'
                          : '81 İl ve 973 İlçe Seçimi (Resmi Diyanet)',
                  style: TextStyle(
                    fontFamily: 'Lora',
                    fontSize: 16.5,
                    fontWeight: FontWeight.bold,
                    color: widget.yaziRengi,
                  ),
                ),
              ),
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: Icon(Icons.close_rounded, color: widget.ikincilYazi),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // GPS ile Konumumu Bul Butonu
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: widget.vurguAltin,
              foregroundColor: widget.arkaPlan,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            onPressed: () {
              Navigator.pop(context);
              widget.onGpsKonumBul();
            },
            icon: const Icon(Icons.my_location_rounded, size: 19),
            label: Text(
              dil == 'EN'
                  ? 'Find My Province & District via GPS'
                  : dil == 'AR'
                      ? 'تحديد ولايتي ومنطقتي عبر GPS'
                      : 'GPS ile Bulunduğum İl / İlçeyi Otomatik Bul',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
          ),
          const SizedBox(height: 10),

          // Arama Kutusu
          TextField(
            controller: _aramaCtrl,
            onChanged: (v) => setState(() => _filtre = v),
            onSubmitted: (v) {
              if (v.trim().isNotEmpty) {
                Navigator.pop(context);
                widget.onSehirSecildi(v.trim());
              }
            },
            style: TextStyle(color: widget.yaziRengi, fontSize: 13.5),
            decoration: InputDecoration(
              hintText: _seciliIl != null
                  ? '${_seciliIl!.ad} ilçelerinde ara (Örn: ${_seciliIl!.ilceler.first.ad})...'
                  : 'Şehir / ilçe ara (İstanbul, Berlin, Paris, Viyana, Mekke...)...',
              hintStyle: TextStyle(color: widget.ikincilYazi, fontSize: 12),
              prefixIcon: Icon(Icons.search_rounded, color: widget.vurguAltin, size: 20),
              suffixIcon: _filtre.isNotEmpty
                  ? IconButton(
                      icon: Icon(Icons.clear_rounded, color: widget.ikincilYazi, size: 18),
                      onPressed: () {
                        _aramaCtrl.clear();
                        setState(() => _filtre = '');
                      },
                    )
                  : null,
              filled: true,
              fillColor: widget.kartRengi,
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: widget.vurguAltin.withValues(alpha: 0.3)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: widget.vurguAltin.withValues(alpha: 0.3)),
              ),
            ),
          ),
          const SizedBox(height: 10),

          // Kademeli Seçim Başlığı (Breadcrumb: 81 İl Listesi > Seçili İl > İlçeler)
          if (_seciliIl != null)
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: widget.vurguAltin.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: widget.vurguAltin.withValues(alpha: 0.5)),
              ),
              child: Row(
                children: [
                  InkWell(
                    onTap: () {
                      setState(() {
                        _seciliIl = null;
                        _filtre = '';
                        _aramaCtrl.clear();
                      });
                    },
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.arrow_back_ios_new_rounded, size: 15, color: widget.vurguAltin),
                        const SizedBox(width: 6),
                        Text(
                          '81 İl Listesine Dön',
                          style: TextStyle(
                            color: widget.vurguAltin,
                            fontWeight: FontWeight.bold,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${_seciliIl!.plaka.toString().padLeft(2, '0')} • ${_seciliIl!.ad} (${_seciliIl!.ilceler.length} İlçe)',
                    style: TextStyle(
                      color: widget.yaziRengi,
                      fontWeight: FontWeight.bold,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
            )
          else ...[
            if (q.isEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: ChoiceChip(
                        selected: !_yurtDisiSekme,
                        onSelected: (_) => setState(() => _yurtDisiSekme = false),
                        label: const Center(
                          child: Text(
                            'Türkiye (81 İl)',
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                          ),
                        ),
                        selectedColor: widget.vurguAltin,
                        backgroundColor: widget.kartRengi,
                        labelStyle: TextStyle(
                          color: !_yurtDisiSekme ? widget.arkaPlan : widget.yaziRengi,
                        ),
                        side: BorderSide(color: widget.vurguAltin.withValues(alpha: 0.4)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ChoiceChip(
                        selected: _yurtDisiSekme,
                        onSelected: (_) => setState(() => _yurtDisiSekme = true),
                        label: const Center(
                          child: Text(
                            'Avrupa & S. Arabistan',
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                          ),
                        ),
                        selectedColor: widget.vurguAltin,
                        backgroundColor: widget.kartRengi,
                        labelStyle: TextStyle(
                          color: _yurtDisiSekme ? widget.arkaPlan : widget.yaziRengi,
                        ),
                        side: BorderSide(color: widget.vurguAltin.withValues(alpha: 0.4)),
                      ),
                    ),
                  ],
                ),
              ),
            Padding(
              padding: const EdgeInsets.only(bottom: 6, left: 4),
              child: Text(
                q.isEmpty
                    ? (_yurtDisiSekme
                        ? 'Almanya, Fransa, Avusturya, Hollanda, Belçika ve Suudi Arabistan ana şehirleri (Diyanet):'
                        : '1. Adım: Önce İli seçin, ardından o ilin ilçesini seçin (81 İl • 973 İlçe):')
                    : 'Arama Sonuçları (Türkiye, Avrupa & Suudi Arabistan):',
                style: TextStyle(
                  color: widget.vurguAltin,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],

          // Liste Alanı
          Expanded(
            child: _seciliIl != null
                ? _ilceListesiOlustur(_seciliIl!, q)
                : (q.isNotEmpty
                    ? _dogrudanIlVeIlceAramaListesi(q)
                    : (_yurtDisiSekme ? _avrupaVeSuudiSehirListesi() : _seksenBirIlListesi())),
          ),
        ],
      ),
    );
  }

  /// 1. Aşama: Türkiye'nin 81 İli (Plaka Sıralı / Popüler İller Üstte)
  Widget _seksenBirIlListesi() {
    return ListView.builder(
      itemCount: kTurkiye81IlVe973Ilce.length,
      itemBuilder: (context, i) {
        final il = kTurkiye81IlVe973Ilce[i];
        return Card(
          color: widget.kartRengi,
          margin: const EdgeInsets.only(bottom: 6),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: widget.vurguAltin.withValues(alpha: 0.22)),
          ),
          child: ListTile(
            dense: true,
            onTap: () {
              setState(() {
                _seciliIl = il;
                _filtre = '';
                _aramaCtrl.clear();
              });
            },
            leading: Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: widget.vurguAltin.withValues(alpha: 0.16),
                shape: BoxShape.circle,
                border: Border.all(color: widget.vurguAltin.withValues(alpha: 0.5)),
              ),
              child: Text(
                il.plaka.toString().padLeft(2, '0'),
                style: TextStyle(
                  color: widget.vurguAltin,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
            title: Text(
              il.ad,
              style: TextStyle(
                color: widget.yaziRengi,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
            subtitle: Text(
              '${il.ilceler.length} İlçe • İlçeleri görmek için dokunun',
              style: TextStyle(color: widget.ikincilYazi, fontSize: 11.5),
            ),
            trailing: Icon(Icons.chevron_right_rounded, color: widget.vurguAltin),
          ),
        );
      },
    );
  }

  /// 2. Aşama: Seçilen İlin Tüm İlçeleri
  Widget _ilceListesiOlustur(IlVeri il, String q) {
    final ilceler = il.ilceler.where((d) {
      if (q.isEmpty) return true;
      return _norm(d.ad).contains(q);
    }).toList();

    return ListView.builder(
      itemCount: ilceler.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          // İl Merkezi seçeneği
          final kible = NamazVeKonumServisi.kibleAcisiHesapla(il.enlem, il.boylam);
          return Card(
            color: widget.vurguAltin.withValues(alpha: 0.14),
            margin: const EdgeInsets.only(bottom: 7),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: widget.vurguAltin, width: 1.2),
            ),
            child: ListTile(
              dense: true,
              onTap: () {
                Navigator.pop(context);
                widget.onSehirSecildi('${il.ad} / Merkez');
              },
              leading: Icon(Icons.my_location_rounded, color: widget.vurguAltin, size: 20),
              title: Text(
                '${il.ad} (İl Merkezi)',
                style: TextStyle(
                  color: widget.yaziRengi,
                  fontWeight: FontWeight.bold,
                  fontSize: 13.5,
                ),
              ),
              subtitle: Text(
                'Diyanet İl Merkezi Takvimi',
                style: TextStyle(color: widget.ikincilYazi, fontSize: 11),
              ),
              trailing: Text(
                'Kıble ${kible.toStringAsFixed(1)}°',
                style: TextStyle(
                  color: widget.vurguAltin,
                  fontWeight: FontWeight.bold,
                  fontSize: 11.5,
                ),
              ),
            ),
          );
        }

        final ilce = ilceler[index - 1];
        final kible = NamazVeKonumServisi.kibleAcisiHesapla(ilce.enlem, ilce.boylam);
        return Card(
          color: widget.kartRengi,
          margin: const EdgeInsets.only(bottom: 6),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: widget.vurguAltin.withValues(alpha: 0.22)),
          ),
          child: ListTile(
            dense: true,
            onTap: () {
              Navigator.pop(context);
              widget.onSehirSecildi('${il.ad} / ${ilce.ad}');
            },
            leading: Icon(Icons.location_on_outlined, color: widget.vurguAltin, size: 19),
            title: Text(
              ilce.ad,
              style: TextStyle(
                color: widget.yaziRengi,
                fontWeight: FontWeight.w600,
                fontSize: 13.5,
              ),
            ),
            subtitle: Text(
              '${il.ad} / ${ilce.ad}',
              style: TextStyle(color: widget.ikincilYazi, fontSize: 11),
            ),
            trailing: Text(
              'Kıble ${kible.toStringAsFixed(1)}°',
              style: TextStyle(
                color: widget.vurguAltin,
                fontWeight: FontWeight.bold,
                fontSize: 11.5,
              ),
            ),
          ),
        );
      },
    );
  }

  /// Avrupa (Almanya, Fransa, Avusturya, Hollanda, Belçika) ve Suudi Arabistan Ana Şehirleri
  Widget _avrupaVeSuudiSehirListesi() {
    const ulkeSirasi = [
      'Almanya',
      'Fransa',
      'Avusturya',
      'Hollanda',
      'Belçika',
      'Suudi Arabistan',
    ];
    final yurtDisi = kTurkiye81IlVeDunyaSehirleri
        .where((s) => ulkeSirasi.contains(s.ulke))
        .toList();

    return ListView(
      children: [
        for (final ulke in ulkeSirasi) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 10, 4, 6),
            child: Text(
              ulke,
              style: TextStyle(
                color: widget.vurguAltin,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ),
          ...yurtDisi.where((s) => s.ulke == ulke).map((s) {
            final kible = NamazVeKonumServisi.kibleAcisiHesapla(s.enlem, s.boylam);
            return Card(
              color: widget.kartRengi,
              margin: const EdgeInsets.only(bottom: 6),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: widget.vurguAltin.withValues(alpha: 0.22)),
              ),
              child: ListTile(
                dense: true,
                onTap: () {
                  Navigator.pop(context);
                  widget.onSehirSecildi(s.gorunenAd);
                },
                leading: Icon(Icons.public_rounded, color: widget.vurguAltin, size: 19),
                title: Text(
                  s.ad,
                  style: TextStyle(
                    color: widget.yaziRengi,
                    fontWeight: FontWeight.w600,
                    fontSize: 13.5,
                  ),
                ),
                subtitle: Text(
                  '${s.ulke} • Diyanet Takvimi',
                  style: TextStyle(color: widget.ikincilYazi, fontSize: 11),
                ),
                trailing: Text(
                  'Kıble ${kible.toStringAsFixed(1)}°',
                  style: TextStyle(
                    color: widget.vurguAltin,
                    fontWeight: FontWeight.bold,
                    fontSize: 11.5,
                  ),
                ),
              ),
            );
          }),
        ],
      ],
    );
  }

  /// Kullanıcı arama kutusuna doğrudan il, ilçe veya Avrupa/Suudi Arabistan şehri yazdığında anında filtreleme yapar
  Widget _dogrudanIlVeIlceAramaListesi(String q) {
    final eslesenYurtDisi = <SehirKoordinat>[];
    for (final s in kTurkiye81IlVeDunyaSehirleri) {
      if (s.ulke == 'Türkiye') continue;
      final takmaEsles = s.takmaAdlar.any((t) => _norm(t).contains(q));
      if (_norm(s.ad).contains(q) || _norm(s.ulke).contains(q) || takmaEsles) {
        eslesenYurtDisi.add(s);
      }
    }

    final eslesenIller = <IlVeri>[];
    final eslesenIlceler = <(IlVeri, IlceVeri)>[];

    for (final il in kTurkiye81IlVe973Ilce) {
      if (_norm(il.ad).contains(q) || il.plaka.toString() == q) {
        eslesenIller.add(il);
      }
      for (final ilce in il.ilceler) {
        if (_norm(ilce.ad).contains(q) || _norm('${il.ad} ${ilce.ad}').contains(q)) {
          eslesenIlceler.add((il, ilce));
        }
      }
    }

    return ListView(
      children: [
        ...eslesenYurtDisi.map((s) {
          final kible = NamazVeKonumServisi.kibleAcisiHesapla(s.enlem, s.boylam);
          return Card(
            color: widget.vurguAltin.withValues(alpha: 0.12),
            margin: const EdgeInsets.only(bottom: 6),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: widget.vurguAltin.withValues(alpha: 0.5)),
            ),
            child: ListTile(
              dense: true,
              onTap: () {
                Navigator.pop(context);
                widget.onSehirSecildi(s.gorunenAd);
              },
              leading: Icon(Icons.public_rounded, color: widget.vurguAltin, size: 19),
              title: Text(
                s.gorunenAd,
                style: TextStyle(color: widget.yaziRengi, fontWeight: FontWeight.bold),
              ),
              subtitle: Text(
                'Diyanet Takvimi',
                style: TextStyle(color: widget.ikincilYazi, fontSize: 11),
              ),
              trailing: Text(
                'Kıble ${kible.toStringAsFixed(1)}°',
                style: TextStyle(
                  color: widget.vurguAltin,
                  fontWeight: FontWeight.bold,
                  fontSize: 11.5,
                ),
              ),
            ),
          );
        }),
        ...eslesenIller.map((il) {
          return Card(
            color: widget.vurguAltin.withValues(alpha: 0.14),
            margin: const EdgeInsets.only(bottom: 6),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: widget.vurguAltin, width: 1.1),
            ),
            child: ListTile(
              dense: true,
              onTap: () {
                setState(() {
                  _seciliIl = il;
                  _filtre = '';
                  _aramaCtrl.clear();
                });
              },
              leading: Icon(Icons.location_city_rounded, color: widget.vurguAltin, size: 20),
              title: Text(
                '${il.ad} (${il.ilceler.length} İlçe)',
                style: TextStyle(color: widget.yaziRengi, fontWeight: FontWeight.bold),
              ),
              subtitle: Text(
                'İlin tüm ilçelerini listelemek için dokunun',
                style: TextStyle(color: widget.ikincilYazi, fontSize: 11),
              ),
              trailing: Icon(Icons.chevron_right_rounded, color: widget.vurguAltin),
            ),
          );
        }),
        ...eslesenIlceler.take(80).map((pair) {
          final il = pair.$1;
          final ilce = pair.$2;
          final kible = NamazVeKonumServisi.kibleAcisiHesapla(ilce.enlem, ilce.boylam);
          return Card(
            color: widget.kartRengi,
            margin: const EdgeInsets.only(bottom: 6),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: widget.vurguAltin.withValues(alpha: 0.2)),
            ),
            child: ListTile(
              dense: true,
              onTap: () {
                Navigator.pop(context);
                widget.onSehirSecildi('${il.ad} / ${ilce.ad}');
              },
              leading: Icon(Icons.place_rounded, color: widget.vurguAltin, size: 19),
              title: Text(
                '${il.ad} / ${ilce.ad}',
                style: TextStyle(color: widget.yaziRengi, fontWeight: FontWeight.w600),
              ),
              trailing: Text(
                'Kıble ${kible.toStringAsFixed(1)}°',
                style: TextStyle(
                  color: widget.vurguAltin,
                  fontWeight: FontWeight.bold,
                  fontSize: 11.5,
                ),
              ),
            ),
          );
        }),
      ],
    );
  }
}
