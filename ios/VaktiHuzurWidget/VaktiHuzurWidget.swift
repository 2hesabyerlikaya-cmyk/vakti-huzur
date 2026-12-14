import WidgetKit
import SwiftUI
import CoreLocation

// ============================================================================
// VAKT-İ BERAAT — iOS 14+ ANA EKRAN & iOS 16+ KİLİT EKRANI WIDGET PAKETİ
// 7 AYRI WİDGET:
// 1. Günlük Namaz Vakitleri & Canlı Sayaç
// 2. Kompakt Karma (Vakit + Günün Ayeti)
// 3. Mini Vakit Sayacı
// 4. Günün Ayeti (Her gece 00:00'da dayOfYear % listeUzunlugu ile otomatik yenilenir)
// 5. Günün Hadisi (Her gece 00:00'da dayOfYear % listeUzunlugu ile otomatik yenilenir)
// 6. Kilit Ekranı & Sıradaki Vakit Canlı Geri Sayım (Text(targetPrayerDate, style: .timer))
// 7. Günlük Zikir & Tesbih Sayacı
// ============================================================================

struct GunlukWidgetMetin {
    let arapca: String
    let tr: String
    let en: String
    let de: String
    let fr: String
    let kaynakTr: String
    let kaynakEn: String
    let kaynakDe: String
    let kaynakFr: String

    func meal(_ dil: String) -> String {
        switch dil.uppercased() {
        case "EN": return en
        case "DE": return de
        case "FR": return fr
        case "AR": return arapca
        default: return tr
        }
    }

    func kaynak(_ dil: String) -> String {
        switch dil.uppercased() {
        case "EN": return kaynakEn
        case "DE": return kaynakDe
        case "FR": return kaynakFr
        default: return kaynakTr
        }
    }
}

private let kGunlukAyetHavuzu: [GunlukWidgetMetin] = [
    GunlukWidgetMetin(
        arapca: "أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ",
        tr: "“Biliniz ki, kalpler ancak Allah’ı anmakla (zikirle) huzur bulur.”",
        en: "“Unquestionably, by the remembrance of Allah do hearts find rest.”",
        de: "„Wahrlich, im Gedenken Allahs finden die Herzen Ruhe.“",
        fr: "« N’est-ce point par l’évocation d’Allah que se tranquillisent les cœurs ? »",
        kaynakTr: "Ra’d Suresi, 28. Ayet",
        kaynakEn: "Surah Ar-Ra’d, 28",
        kaynakDe: "Sure Ar-Ra’d, Vers 28",
        kaynakFr: "Sourate Ar-Ra’d, 28"
    ),
    GunlukWidgetMetin(
        arapca: "فَإِنَّ مَعَ الْعُسْرِ يُسْرًا ۝ إِنَّ مَعَ الْعُسْرِ يُسْرًا",
        tr: "“Şüphesiz güçlükle beraber bir kolaylık vardır. Gerçekten, güçlükle beraber bir kolaylık vardır.”",
        en: "“For indeed, with hardship comes ease. Indeed, with hardship comes ease.”",
        de: "„Wahrlich, mit der Erschwernis ist Erleichterung. Wahrlich, mit der Erschwernis ist Erleichterung.“",
        fr: "« Car vraiment, avec la difficulté il y a une facilité. Oui, avec la difficulté il y a une facilité. »",
        kaynakTr: "İnşirah Suresi, 5-6. Ayetler",
        kaynakEn: "Surah Ash-Sharh, 5-6",
        kaynakDe: "Sure Asch-Scharh, 5-6",
        kaynakFr: "Sourate Ach-Charh, 5-6"
    ),
    GunlukWidgetMetin(
        arapca: "يَا أَيُّهَا الَّذِينَ آمَنُوا اسْتَعِينُوا بِالصَّبْرِ وَالصَّلَاةِ إِنَّ اللَّهَ مَعَ الصَّابِرِينَ",
        tr: "“Ey iman edenler! Sabır ve namaz ile Allah’tan yardım dileyin. Şüphesiz Allah sabredenlerle beraberdir.”",
        en: "“O you who have believed, seek help through patience and prayer. Indeed, Allah is with the patient.”",
        de: "„O die ihr glaubt, sucht Hilfe in der Geduld und im Gebet! Gewiss, Allah ist mit den Standhaften.“",
        fr: "« Ô les croyants ! Cherchez secours dans l’endurance et la Salât. Car Allah est avec les endurants. »",
        kaynakTr: "Bakara Suresi, 153. Ayet",
        kaynakEn: "Surah Al-Baqarah, 153",
        kaynakDe: "Sure Al-Baqara, Vers 153",
        kaynakFr: "Sourate Al-Baqara, 153"
    ),
    GunlukWidgetMetin(
        arapca: "لَا يُكَلِّفُ اللَّهُ نَفْسًا إِلَّا وُسْعَهَا",
        tr: "“Allah hiçbir kimseye gücünün yettiğinden başkasını yüklemez.”",
        en: "“Allah does not charge a soul except within its capacity.”",
        de: "„Allah erlegt keiner Seele mehr auf, als sie zu leisten vermag.“",
        fr: "« Allah n’impose à aucune âme une charge supérieure à sa capacité. »",
        kaynakTr: "Bakara Suresi, 286. Ayet",
        kaynakEn: "Surah Al-Baqarah, 286",
        kaynakDe: "Sure Al-Baqara, Vers 286",
        kaynakFr: "Sourate Al-Baqara, 286"
    ),
    GunlukWidgetMetin(
        arapca: "وَإِذَا سَأَلَكَ عِبَادِي عَنِّي فَإِنِّي قَرِيبٌ أُجِيبُ دَعْوَةَ الدَّاعِ إِذَا دَعَانِ",
        tr: "“Kullarım beni senden sorarlarsa, bilsinler ki gerçekten ben onlara çok yakınım. Bana dua edince dua edenin duasına icabet ederim.”",
        en: "“When My servants ask you concerning Me, indeed I am near. I respond to the invocation of the supplicant.”",
        de: "„Und wenn Meine Diener dich nach Mir fragen, so bin Ich nahe; Ich antworte dem Ruf des Bittenden, wenn er Mich anruft.“",
        fr: "« Et quand Mes serviteurs t’interrogent sur Moi, alors Je suis tout proche : Je réponds à l’appel de celui qui Me prie. »",
        kaynakTr: "Bakara Suresi, 186. Ayet",
        kaynakEn: "Surah Al-Baqarah, 186",
        kaynakDe: "Sure Al-Baqara, Vers 186",
        kaynakFr: "Sourate Al-Baqara, 186"
    ),
    GunlukWidgetMetin(
        arapca: "وَمَنْ يَتَّقِ اللَّهَ يَجْعَلْ لَهُ مَخْرَجًا ۝ وَيَرُزْقْهُ مِنْ حَيْثُ لَا يَحْتَسِبُ",
        tr: "“Kim Allah’tan korkup sakınırsa, Allah ona bir çıkış yolu ihsan eder ve onu ummadığı yerden rızıklandırır.”",
        en: "“Whoever fears Allah, He will make for him a way out and provide for him from where he does not expect.”",
        de: "„Und wer Allah fürchtet, dem schafft Er einen Ausweg und versorgt ihn, von wo er nicht damit rechnet.“",
        fr: "« Et quiconque craint Allah, Il lui donnera une issue favorable, et lui accordera Ses dons par des moyens insoupçonnés. »",
        kaynakTr: "Talâk Suresi, 2-3. Ayetler",
        kaynakEn: "Surah At-Talaq, 2-3",
        kaynakDe: "Sure At-Talaq, 2-3",
        kaynakFr: "Sourate At-Talaq, 2-3"
    ),
    GunlukWidgetMetin(
        arapca: "رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الْآخِرَةِ حَسَنَةً وَقِنَا عَذَابَ النَّارِ",
        tr: "“Rabbimiz! Bize dünyada da iyilik ve güzellik ver, ahirette de iyilik ve güzellik ver; bizi ateş azabından koru.”",
        en: "“Our Lord! Grant us good in this world and good in the Hereafter, and protect us from the Fire.”",
        de: "„Unser Herr, gib uns im Diesseits Gutes und im Jenseits Gutes und bewahre uns vor der Strafe des Feuers!“",
        fr: "« Seigneur ! Accorde-nous belle part ici-bas, et belle part aussi dans l’au-delà ; et protège-nous du châtiment du Feu. »",
        kaynakTr: "Bakara Suresi, 201. Ayet",
        kaynakEn: "Surah Al-Baqarah, 201",
        kaynakDe: "Sure Al-Baqara, Vers 201",
        kaynakFr: "Sourate Al-Baqara, 201"
    )
]

private let kGunlukHadisHavuzu: [GunlukWidgetMetin] = [
    GunlukWidgetMetin(
        arapca: "إِنَّمَا الأَعْمَالُ بِالنِّيَّاتِ",
        tr: "“Ameller niyetlere göredir; herkes için ancak niyet ettiği şey vardır.”",
        en: "“Actions are judged by intentions, and every person shall have what they intended.”",
        de: "„Die Taten sind entsprechend den Absichten, und jedem Menschen gebührt das, was er beabsichtigt hat.“",
        fr: "« Les actes ne valent que par les intentions, et chacun n’a pour lui que ce qu’il a eu réellement l’intention de faire. »",
        kaynakTr: "Sahih-i Buhârî, İman, 1",
        kaynakEn: "Sahih al-Bukhari, 1",
        kaynakDe: "Sahih al-Buchari, 1",
        kaynakFr: "Sahih al-Boukhari, 1"
    ),
    GunlukWidgetMetin(
        arapca: "خَيْرُكُمْ مَنْ تَعَلَّمَ الْقُرْآنَ وَعَلَّمَهُ",
        tr: "“Sizin en hayırlınız, Kur’an’ı öğrenen ve onu başkalarına öğretendir.”",
        en: "“The best among you are those who learn the Qur’an and teach it.”",
        de: "„Der Beste unter euch ist derjenige, der den Koran lernt und ihn lehrt.“",
        fr: "« Le meilleur d’entre vous est celui qui apprend le Coran et l’enseigne. »",
        kaynakTr: "Sahih-i Buhârî, Fedâilü’l-Kur’ân, 21",
        kaynakEn: "Sahih al-Bukhari, 5027",
        kaynakDe: "Sahih al-Buchari, 5027",
        kaynakFr: "Sahih al-Boukhari, 5027"
    ),
    GunlukWidgetMetin(
        arapca: "يَسِّرُوا وَلَا تُعَسِّرُوا وَبَشِّرُوا وَلَا تُنَفِّرُوا",
        tr: "“Kolaylaştırınız, zorlaştırmayınız; müjdeleyiniz, nefret ettirmeyiniz.”",
        en: "“Make things easy and do not make them difficult; give glad tidings and do not repel people.”",
        de: "„Erleichtert und erschwert nicht; verkündet frohe Botschaft und schreckt nicht ab.“",
        fr: "« Facilitez les choses et ne les rendez pas difficiles ; annoncez la bonne nouvelle et ne faites pas fuir. »",
        kaynakTr: "Sahih-i Buhârî, İlim, 11",
        kaynakEn: "Sahih al-Bukhari, 69",
        kaynakDe: "Sahih al-Buchari, 69",
        kaynakFr: "Sahih al-Boukhari, 69"
    ),
    GunlukWidgetMetin(
        arapca: "الطُّهُورُ شَطْرُ الْإِيمَانِ",
        tr: "“Temizlik imanın yarısıdır; Elhamdülillah mizanı doldurur.”",
        en: "“Cleanliness is half of faith, and Alhamdulillah fills the scale.”",
        de: "„Die Reinheit ist die Hälfte des Glaubens, und Alhamdulillah füllt die Waagschale.“",
        fr: "« La pureté est la moitié de la foi, et Alhamdoulillah remplit la balance. »",
        kaynakTr: "Sahih-i Müslim, Tahâret, 1",
        kaynakEn: "Sahih Muslim, 223",
        kaynakDe: "Sahih Muslim, 223",
        kaynakFr: "Sahih Mouslim, 223"
    ),
    GunlukWidgetMetin(
        arapca: "تَبَسُّمُكَ فِي وَجْهِ أَخِيكَ لَكَ صَدَقَةٌ",
        tr: "“Kardeşinin yüzüne tebessüm etmen senin için bir sadakadır.”",
        en: "“Your smiling in the face of your brother is charity for you.”",
        de: "„Dein Lächeln in das Gesicht deines Bruders ist eine Sadaqa (Almosen) für dich.“",
        fr: "« Ton sourire à ton frère est une aumône (Sadaqa) pour toi. »",
        kaynakTr: "Sünen-i Tirmizî, Birr, 36",
        kaynakEn: "Jami at-Tirmidhi, 1956",
        kaynakDe: "Dschami at-Tirmidhi, 1956",
        kaynakFr: "Jami at-Tirmidhi, 1956"
    ),
    GunlukWidgetMetin(
        arapca: "مَنْ لَا يَرْحَمْ لَا يُرْحَمْ",
        tr: "“Merhamet etmeyene merhamet olunmaz.”",
        en: "“Whoever does not show mercy will not be shown mercy.”",
        de: "„Wer keine Barmherzigkeit zeigt, dem wird keine Barmherzigkeit erwiesen.“",
        fr: "« Celui qui ne fait pas miséricorde, on ne lui fera pas miséricorde. »",
        kaynakTr: "Sahih-i Buhârî, Edeb, 18",
        kaynakEn: "Sahih al-Bukhari, 5997",
        kaynakDe: "Sahih al-Buchari, 5997",
        kaynakFr: "Sahih al-Boukhari, 5997"
    ),
    GunlukWidgetMetin(
        arapca: "الدُّعَاءُ هُوَ الْعِبَادَةُ",
        tr: "“Dua ibadetin ta kendisidir.”",
        en: "“Supplication (Dua) is the essence of worship.”",
        de: "„Das Bittgebet (Dua) ist der Kern des Gottesdienstes.“",
        fr: "« L’invocation (Doua) est l’essence même de l’adoration. »",
        kaynakTr: "Sünen-i Tirmizî, Daavât, 1",
        kaynakEn: "Jami at-Tirmidhi, 3372",
        kaynakDe: "Dschami at-Tirmidhi, 3372",
        kaynakFr: "Jami at-Tirmidhi, 3372"
    )
]

private func temizMetin(_ metin: String) -> String {
    let emojiler = ["✨", "☪️", "☪", "⏳", "📿", "🕌", "🔊"]
    var sonuc = metin
    for e in emojiler {
        sonuc = sonuc.replacingOccurrences(of: e, with: "")
    }
    return sonuc.trimmingCharacters(in: .whitespacesAndNewlines)
}

struct VaktiHuzurEntry: TimelineEntry {
    let date: Date
    let hedefTarih: Date
    let konum: String
    let hicriTarih: String
    let siradakiVakit: String
    let siradakiVakitKisa: String
    let siradakiVakitSaat: String
    let mevcutVakitEtiket: String
    let kalanSure: String
    let imsak: String
    let gunes: String
    let ogle: String
    let ikindi: String
    let aksam: String
    let yatsi: String
    let etImsak: String
    let etGunes: String
    let etOgle: String
    let etIkindi: String
    let etAksam: String
    let etYatsi: String

    // Ayet Widget Verileri
    let ayetBaslik: String
    let ayetArapca: String
    let ayetMeal: String
    let ayetKaynak: String

    // Hadis Widget Verileri
    let hadisBaslik: String
    let hadisArapca: String
    let hadisMeal: String
    let hadisKaynak: String

    // Zikir Widget Verileri
    let zikirArapca: String
    let zikirOkunus: String
    let zikirAnlam: String
    let zikirSayac: String
}

struct VaktiHuzurProvider: TimelineProvider {
    let appGroupId = "group.com.berat.vaktiberaat"
    let legacyGroupId1 = "group.com.vaktiberaat.app"
    let legacyGroupId2 = "group.com.vaktihuzur.app"

    func placeholder(in context: Context) -> VaktiHuzurEntry {
        ornekEntry(for: Date())
    }

    func getSnapshot(in context: Context, completion: @escaping (VaktiHuzurEntry) -> Void) {
        completion(kayitliVeridenEntry(for: Date()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<VaktiHuzurEntry>) -> Void) {
        let simdi = Date()
        let takvim = Calendar.current
        let ufukTarihi = simdi.addingTimeInterval(48 * 3600)

        // Önümüzdeki 48 saat boyunca TÜM vakit geçiş anlarını ve gece yarısı (00:00:01)
        // dönümlerini önceden Timeline içine ekle — böylece iOS arka planda yeniden yüklemeyi
        // ertelediğinde bile widget hiçbir vakitte ve gece yarısında asla donmaz veya kaymaz.
        var gecisTarihleri: [Date] = [simdi]

        let bugunBas = takvim.startOfDay(for: simdi)
        if let yarinGeceYarisi = takvim.date(byAdding: .day, value: 1, to: bugunBas)?.addingTimeInterval(60) {
            gecisTarihleri.append(yarinGeceYarisi)
        }
        if let oburGunGeceYarisi = takvim.date(byAdding: .day, value: 2, to: bugunBas)?.addingTimeInterval(60) {
            gecisTarihleri.append(oburGunGeceYarisi)
        }

        var imlec = simdi
        var guvenlikSayac = 0
        while imlec < ufukTarihi && guvenlikSayac < 16 {
            let e = kayitliVeridenEntry(for: imlec)
            let sonrakiGecis = e.hedefTarih.addingTimeInterval(1)
            if sonrakiGecis <= imlec {
                break
            }
            if sonrakiGecis < ufukTarihi {
                gecisTarihleri.append(sonrakiGecis)
            }
            imlec = sonrakiGecis
            guvenlikSayac += 1
        }

        // Kronolojik sırala ve birbirine 2 saniyeden yakın kopyaları temizle
        gecisTarihleri.sort()
        var benzersizTarihler: [Date] = []
        for t in gecisTarihleri {
            if let son = benzersizTarihler.last, t.timeIntervalSince(son) < 2.0 {
                continue
            }
            benzersizTarihler.append(t)
        }

        let entries = benzersizTarihler.map { kayitliVeridenEntry(for: $0) }
        let ilkHedef = entries.first?.hedefTarih ?? simdi.addingTimeInterval(3600)
        let geceYarisi = takvim.date(byAdding: .day, value: 1, to: bugunBas)?.addingTimeInterval(2)
            ?? simdi.addingTimeInterval(86400)
        let sonrakiYenileme = min(ilkHedef.addingTimeInterval(2), geceYarisi)

        let timeline = Timeline(entries: entries, policy: .after(sonrakiYenileme))
        completion(timeline)
    }

    private func saatDakikaParcala(_ saatStr: String) -> (Int, Int)? {
        let temiz = saatStr.trimmingCharacters(in: .whitespacesAndNewlines)
        let parcalar = temiz.split(separator: ":")
        guard parcalar.count >= 2,
              let h = Int(parcalar[0].prefix(2)),
              let m = Int(parcalar[1].prefix(2)) else {
            return nil
        }
        return (max(0, min(23, h)), max(0, min(59, m)))
    }

    private func isoTarihAnahtari(_ date: Date) -> String {
        let comp = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", comp.year ?? 2026, comp.month ?? 1, comp.day ?? 1)
    }

    // MARK: - Çevrimdışı & Sideloadly Garantili Diyanet (Method=13) Astronomik Vakit Hesaplayıcı
    // App Group UserDefaults Sideloadly ortamında okunamasa bile mevcut tarih, koordinat
    // ve T.C. Diyanet İşleri Başkanlığı hesaplama parametreleriyle (Fajr 18°, İşa 17°, Temkin +5/-7/+4/+7)
    // birebir aynı günlük namaz vakitlerini hesaplar.
    private func diyanetVakitleriniHesapla(
        enlem: Double,
        boylam: Double,
        tarih: Date
    ) -> (imsak: String, gunes: String, ogle: String, ikindi: String, aksam: String, yatsi: String) {
        var localCal = Calendar(identifier: .gregorian)
        localCal.timeZone = TimeZone.current
        let comp = localCal.dateComponents([.year, .month, .day], from: tarih)
        var y = Double(comp.year ?? 2026)
        var m = Double(comp.month ?? 12)
        let d = Double(comp.day ?? 14)
        if m <= 2 {
            y -= 1
            m += 12
        }
        let A = floor(y / 100.0)
        let B = 2.0 - A + floor(A / 4.0)
        let jd = floor(365.25 * (y + 4716.0)) + floor(30.6001 * (m + 1.0)) + d + B - 1524.5

        let deg2rad = Double.pi / 180.0
        let rad2deg = 180.0 / Double.pi
        let tz = Double(TimeZone.current.secondsFromGMT(for: tarih)) / 3600.0
        let latRad = enlem * deg2rad
        let noonApprox = 12.0 + tz - boylam / 15.0

        func sunPosition(julianDay: Double) -> (decl: Double, eqT: Double) {
            let D = julianDay - 2451545.0
            let g = (357.529 + 0.98560028 * D) * deg2rad
            let q = 280.459 + 0.98564736 * D
            var L = (q + 1.915 * sin(g) + 0.020 * sin(2.0 * g)).truncatingRemainder(dividingBy: 360.0)
            if L < 0 { L += 360.0 }
            let e = (23.439 - 0.00000036 * D) * deg2rad
            let lRad = L * deg2rad
            var ra = (atan2(cos(e) * sin(lRad), cos(lRad)) * rad2deg) / 15.0
            ra = ra.truncatingRemainder(dividingBy: 24.0)
            if ra < 0 { ra += 24.0 }
            let decl = asin(sin(e) * sin(lRad))
            var eqT = q / 15.0 - ra
            while eqT > 12.0 { eqT -= 24.0 }
            while eqT < -12.0 { eqT += 24.0 }
            return (decl, eqT)
        }

        func hourAngle(angleDeg: Double, declRad: Double) -> Double {
            let top = -sin(angleDeg * deg2rad) - sin(latRad) * sin(declRad)
            let bot = cos(latRad) * cos(declRad)
            if abs(bot) < 1e-9 { return 0.0 }
            let cosVal = max(-1.0, min(1.0, top / bot))
            return (acos(cosVal) * rad2deg) / 15.0
        }

        let pNoon = sunPosition(julianDay: jd + (noonApprox - tz) / 24.0)
        let dhuhrH = 12.0 + tz - boylam / 15.0 - pNoon.eqT + (5.0 / 60.0)

        let pFajr = sunPosition(julianDay: jd + (noonApprox - 5.0 - tz) / 24.0)
        let fajrH = (12.0 + tz - boylam / 15.0 - pFajr.eqT) - hourAngle(angleDeg: 18.0, declRad: pFajr.decl)

        let pSun = sunPosition(julianDay: jd + (noonApprox - 4.0 - tz) / 24.0)
        let sunH = (12.0 + tz - boylam / 15.0 - pSun.eqT) - hourAngle(angleDeg: 0.833, declRad: pSun.decl) - (7.0 / 60.0)

        let pAsr = sunPosition(julianDay: jd + (noonApprox + 2.5 - tz) / 24.0)
        let asrAlt = -atan(1.0 / (1.0 + tan(abs(latRad - pAsr.decl)))) * rad2deg
        let asrH = (12.0 + tz - boylam / 15.0 - pAsr.eqT) + hourAngle(angleDeg: asrAlt, declRad: pAsr.decl) + (4.0 / 60.0)

        let pMagh = sunPosition(julianDay: jd + (noonApprox + 4.5 - tz) / 24.0)
        let maghH = (12.0 + tz - boylam / 15.0 - pMagh.eqT) + hourAngle(angleDeg: 0.833, declRad: pMagh.decl) + (7.0 / 60.0)

        let pIsha = sunPosition(julianDay: jd + (noonApprox + 6.0 - tz) / 24.0)
        let ishaH = (12.0 + tz - boylam / 15.0 - pIsha.eqT) + hourAngle(angleDeg: 17.0, declRad: pIsha.decl)

        func fmt(_ hours: Double) -> String {
            var totMin = Int((hours * 60.0).rounded())
            totMin = ((totMin % 1440) + 1440) % 1440
            return String(format: "%02d:%02d", totMin / 60, totMin % 60)
        }

        return (fmt(fajrH), fmt(sunH), fmt(dhuhrH), fmt(asrH), fmt(maghH), fmt(ishaH))
    }

    private func mevcutKoordinatlariBelirle(
        enlemStr: String,
        boylamStr: String,
        konumAdi: String
    ) -> (lat: Double, lon: Double) {
        if let lat = Double(enlemStr), let lon = Double(boylamStr),
           abs(lat) > 0.01, abs(lon) > 0.01 {
            return (lat, lon)
        }
        // Sideloadly ortamında App Group okunamazsa cihazın önbellekteki son konumunu kontrol et
        let mgr = CLLocationManager()
        if let loc = mgr.location {
            let lat = loc.coordinate.latitude
            let lon = loc.coordinate.longitude
            if abs(lat) > 0.01 && abs(lon) > 0.01 {
                return (lat, lon)
            }
        }
        let lower = konumAdi.lowercased()
        if lower.contains("ankara") { return (39.9334, 32.8597) }
        if lower.contains("izmir") { return (38.4237, 27.1428) }
        if lower.contains("bursa") { return (40.1885, 29.0610) }
        if lower.contains("antalya") { return (36.8969, 30.7133) }
        if lower.contains("konya") { return (37.8746, 32.4932) }
        if lower.contains("mekke") || lower.contains("mecca") { return (21.4225, 39.8262) }
        if lower.contains("medine") || lower.contains("medina") { return (24.4672, 39.6112) }
        // Varsayılan İstanbul / Fatih
        return (41.0082, 28.9784)
    }

    private func gununVakitleriniOku(
        for targetDate: Date,
        rawJson: String,
        kayitliTarihIso: String,
        yarinIso: String,
        kayitliBugunVakit: (imsak: String, gunes: String, ogle: String, ikindi: String, aksam: String, yatsi: String)?,
        kayitliYarinVakit: (imsak: String, gunes: String, ogle: String, ikindi: String, aksam: String, yatsi: String)?,
        hesaplananDiyanetVakit: (imsak: String, gunes: String, ogle: String, ikindi: String, aksam: String, yatsi: String)
    ) -> (imsak: String, gunes: String, ogle: String, ikindi: String, aksam: String, yatsi: String) {
        let key = isoTarihAnahtari(targetDate)
        if !rawJson.isEmpty,
           let data = rawJson.data(using: .utf8),
           let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let gunObj = root[key] as? [String: Any] {
            let im = temizMetin(gunObj["imsak"] as? String ?? "")
            let ya = temizMetin(gunObj["yatsi"] as? String ?? "")
            if !im.isEmpty && !ya.isEmpty {
                let gu = temizMetin(gunObj["gunes"] as? String ?? "")
                let og = temizMetin(gunObj["ogle"] as? String ?? "")
                let ik = temizMetin(gunObj["ikindi"] as? String ?? "")
                let ak = temizMetin(gunObj["aksam"] as? String ?? "")
                return (
                    im,
                    gu.isEmpty ? hesaplananDiyanetVakit.gunes : gu,
                    og.isEmpty ? hesaplananDiyanetVakit.ogle : og,
                    ik.isEmpty ? hesaplananDiyanetVakit.ikindi : ik,
                    ak.isEmpty ? hesaplananDiyanetVakit.aksam : ak,
                    ya
                )
            }
        }
        if !kayitliTarihIso.isEmpty && kayitliTarihIso == key, let bugunV = kayitliBugunVakit {
            return bugunV
        }
        if !yarinIso.isEmpty && yarinIso == key, let yarinV = kayitliYarinVakit {
            return yarinV
        }
        // Sideloadly / güncel olmayan App Group durumunda ASLA eski sabit saatlere düşme;
        // her zaman o günkü ve konumdaki gerçek Diyanet (method=13) saatlerini döndür!
        return hesaplananDiyanetVakit
    }

    private func hesaplaSiradakiVakit(
        refDate: Date,
        dil: String,
        vakitler: [(ad: String, saat: String)],
        yarinImsakSaat: String
    ) -> (baslik: String, kisaAd: String, saat: String, mevcutEtiket: String, hedefTarih: Date, kalanMetin: String) {
        let takvim = Calendar.current
        let onEk: String
        let suAnOnEk: String
        switch dil.uppercased() {
        case "EN":
            onEk = "Next:"
            suAnOnEk = "Now:"
        case "DE":
            onEk = "Nächstes:"
            suAnOnEk = "Aktuell:"
        case "FR":
            onEk = "Suivante :"
            suAnOnEk = "Actuel :"
        default:
            onEk = "Sıradaki:"
            suAnOnEk = "Şu an:"
        }

        for i in 0..<vakitler.count {
            let v = vakitler[i]
            if let (h, m) = saatDakikaParcala(v.saat),
               let aday = takvim.date(bySettingHour: h, minute: m, second: 0, of: refDate),
               aday > refDate {
                let farkSn = max(60, Int(aday.timeIntervalSince(refDate)))
                let saatFark = farkSn / 3600
                let dkFark = (farkSn % 3600) / 60
                let kalanStr = String(format: "%02ds %02ddk", saatFark, dkFark)
                let mevcutAd = i == 0 ? (vakitler.last?.ad ?? "Yatsı") : vakitler[i - 1].ad
                return ("\(onEk) \(v.ad)", v.ad, v.saat, "\(suAnOnEk) \(mevcutAd)", aday, kalanStr)
            }
        }

        // Tüm vakitler geçtiyse yarının GERÇEK İmsak vakti
        let ilk = vakitler.first ?? ("İmsak", "05:48")
        let gercekYarinImsak = yarinImsakSaat.isEmpty ? ilk.saat : yarinImsakSaat
        let yarin = takvim.date(byAdding: .day, value: 1, to: refDate) ?? refDate.addingTimeInterval(86400)
        let (ih, im) = saatDakikaParcala(gercekYarinImsak) ?? (5, 48)
        let hedef = takvim.date(bySettingHour: ih, minute: im, second: 0, of: yarin)
            ?? refDate.addingTimeInterval(3600)
        let farkSn = max(60, Int(hedef.timeIntervalSince(refDate)))
        let saatFark = farkSn / 3600
        let dkFark = (farkSn % 3600) / 60
        let kalanStr = String(format: "%02ds %02ddk", saatFark, dkFark)
        let sonAd = vakitler.last?.ad ?? "Yatsı"
        return ("\(onEk) \(ilk.ad)", ilk.ad, gercekYarinImsak, "\(suAnOnEk) \(sonAd)", hedef, kalanStr)
    }

    private func kayitliVeridenEntry(for entryDate: Date) -> VaktiHuzurEntry {
        // Sideloadly / App Store ortak App Group ve UserDefaults havuzu
        let dynamicBundleGroup: String? = {
            let extId = Bundle.main.bundleIdentifier ?? ""
            if let dotIdx = extId.lastIndex(of: ".") {
                return "group.\(String(extId[..<dotIdx]))"
            }
            return nil
        }()
        var candidateSuites: [UserDefaults] = []
        for gid in [appGroupId, dynamicBundleGroup, legacyGroupId1, legacyGroupId2].compactMap({ $0 }) {
            if let ud = UserDefaults(suiteName: gid) {
                candidateSuites.append(ud)
            }
        }
        let stdDefaults = UserDefaults.standard

        func oku(_ anahtar: String, varsayilan: String) -> String {
            for ud in candidateSuites {
                if let v = ud.string(forKey: anahtar), !v.isEmpty {
                    return temizMetin(v)
                }
            }
            if let v = stdDefaults.string(forKey: "flutter.\(anahtar)"), !v.isEmpty {
                return temizMetin(v)
            }
            if let v = stdDefaults.string(forKey: anahtar), !v.isEmpty {
                return temizMetin(v)
            }
            return temizMetin(varsayilan)
        }

        func okuHam(_ anahtar: String) -> String {
            for ud in candidateSuites {
                if let v = ud.string(forKey: anahtar), !v.isEmpty { return v }
            }
            if let v = stdDefaults.string(forKey: "flutter.\(anahtar)"), !v.isEmpty { return v }
            if let v = stdDefaults.string(forKey: anahtar), !v.isEmpty { return v }
            return ""
        }

        let dil = oku("widget_dil", varsayilan: "TR")
        let offset = Int(oku("widget_offset", varsayilan: "0")) ?? 0
        let dayOfYear = Calendar.current.ordinality(of: .day, in: .year, for: entryDate) ?? 1
        let konumAdi = oku("widget_konum", varsayilan: "İstanbul")
        let koordinat = mevcutKoordinatlariBelirle(
            enlemStr: oku("widget_enlem", varsayilan: ""),
            boylamStr: oku("widget_boylam", varsayilan: ""),
            konumAdi: konumAdi
        )

        let bugunHesaplanan = diyanetVakitleriniHesapla(
            enlem: koordinat.lat,
            boylam: koordinat.lon,
            tarih: entryDate
        )
        let yarinDate = Calendar.current.date(byAdding: .day, value: 1, to: entryDate)
            ?? entryDate.addingTimeInterval(86400)
        let yarinHesaplanan = diyanetVakitleriniHesapla(
            enlem: koordinat.lat,
            boylam: koordinat.lon,
            tarih: yarinDate
        )

        let kayitliTarihIso = oku("widget_tarih_iso", varsayilan: "")
        let yarinIso = oku("widget_yarin_tarih_iso", varsayilan: "")
        let rawTakvimJson = okuHam("widget_gunluk_vakitler_json")

        let imStr = oku("widget_imsak", varsayilan: "")
        let guStr = oku("widget_gunes", varsayilan: "")
        let ogStr = oku("widget_ogle", varsayilan: "")
        let ikStr = oku("widget_ikindi", varsayilan: "")
        let akStr = oku("widget_aksam", varsayilan: "")
        let yaStr = oku("widget_yatsi", varsayilan: "")
        let kayitliBugunVakit: (imsak: String, gunes: String, ogle: String, ikindi: String, aksam: String, yatsi: String)? =
            (!imStr.isEmpty && !yaStr.isEmpty)
            ? (
                imStr,
                guStr.isEmpty ? bugunHesaplanan.gunes : guStr,
                ogStr.isEmpty ? bugunHesaplanan.ogle : ogStr,
                ikStr.isEmpty ? bugunHesaplanan.ikindi : ikStr,
                akStr.isEmpty ? bugunHesaplanan.aksam : akStr,
                yaStr
            )
            : nil

        let yImStr = oku("widget_yarin_imsak", varsayilan: "")
        let yYaStr = oku("widget_yarin_yatsi", varsayilan: "")
        let kayitliYarinVakit: (imsak: String, gunes: String, ogle: String, ikindi: String, aksam: String, yatsi: String)? =
            (!yImStr.isEmpty && !yYaStr.isEmpty)
            ? (
                yImStr,
                oku("widget_yarin_gunes", varsayilan: yarinHesaplanan.gunes),
                oku("widget_yarin_ogle", varsayilan: yarinHesaplanan.ogle),
                oku("widget_yarin_ikindi", varsayilan: yarinHesaplanan.ikindi),
                oku("widget_yarin_aksam", varsayilan: yarinHesaplanan.aksam),
                yYaStr
            )
            : nil

        let gunVakit = gununVakitleriniOku(
            for: entryDate,
            rawJson: rawTakvimJson,
            kayitliTarihIso: kayitliTarihIso,
            yarinIso: yarinIso,
            kayitliBugunVakit: kayitliBugunVakit,
            kayitliYarinVakit: kayitliYarinVakit,
            hesaplananDiyanetVakit: bugunHesaplanan
        )
        let ertesiGunVakit = gununVakitleriniOku(
            for: yarinDate,
            rawJson: rawTakvimJson,
            kayitliTarihIso: kayitliTarihIso,
            yarinIso: yarinIso,
            kayitliBugunVakit: kayitliBugunVakit,
            kayitliYarinVakit: kayitliYarinVakit,
            hesaplananDiyanetVakit: yarinHesaplanan
        )

        let imsak = gunVakit.imsak
        let gunes = gunVakit.gunes
        let ogle = gunVakit.ogle
        let ikindi = gunVakit.ikindi
        let aksam = gunVakit.aksam
        let yatsi = gunVakit.yatsi

        let etImsak = oku("widget_etiket_imsak", varsayilan: "İmsak")
        let etGunes = oku("widget_etiket_gunes", varsayilan: "Güneş")
        let etOgle = oku("widget_etiket_ogle", varsayilan: "Öğle")
        let etIkindi = oku("widget_etiket_ikindi", varsayilan: "İkindi")
        let etAksam = oku("widget_etiket_aksam", varsayilan: "Akşam")
        let etYatsi = oku("widget_etiket_yatsi", varsayilan: "Yatsı")

        let vakitListesi: [(ad: String, saat: String)] = [
            (etImsak, imsak),
            (etGunes, gunes),
            (etOgle, ogle),
            (etIkindi, ikindi),
            (etAksam, aksam),
            (etYatsi, yatsi)
        ]

        let canliSiradaki = hesaplaSiradakiVakit(
            refDate: entryDate,
            dil: dil,
            vakitler: vakitListesi,
            yarinImsakSaat: ertesiGunVakit.imsak
        )

        // Yılın gününe göre (dayOfYear % listeUzunlugu) her gece 00:00'da otomatik değişen Ayet ve Hadis
        let ayetIdx = abs(dayOfYear + offset) % kGunlukAyetHavuzu.count
        let hadisIdx = abs(dayOfYear + offset) % kGunlukHadisHavuzu.count
        let gunlukAyet = kGunlukAyetHavuzu[ayetIdx]
        let gunlukHadis = kGunlukHadisHavuzu[hadisIdx]

        let varsayilanAyetBaslik: String
        let varsayilanHadisBaslik: String
        switch dil.uppercased() {
        case "EN":
            varsayilanAyetBaslik = "Vakt-i Beraat • Verse of the Day"
            varsayilanHadisBaslik = "Vakt-i Beraat • Hadith of the Day"
        case "DE":
            varsayilanAyetBaslik = "Vakt-i Beraat • Vers des Tages"
            varsayilanHadisBaslik = "Vakt-i Beraat • Hadith des Tages"
        case "FR":
            varsayilanAyetBaslik = "Vakt-i Beraat • Verset du Jour"
            varsayilanHadisBaslik = "Vakt-i Beraat • Hadith du Jour"
        default:
            varsayilanAyetBaslik = "Vakt-i Beraat • Günün Ayeti"
            varsayilanHadisBaslik = "Vakt-i Beraat • Günün Hadisi"
        }

        // Eğer bugün uygulama içinden senkronize edilmişse onu, gün değişmişse (00:00 sonrası) dayOfYear içeriğini göster
        let sonSenkronGun = Int(oku("widget_son_gun", varsayilan: "0")) ?? 0
        let ayniGunMu = (sonSenkronGun == dayOfYear)

        let ayetBaslik = ayniGunMu ? oku("widget_ayet_baslik", varsayilan: varsayilanAyetBaslik) : varsayilanAyetBaslik
        let ayetArapca = ayniGunMu ? oku("widget_ayet_arapca", varsayilan: gunlukAyet.arapca) : gunlukAyet.arapca
        let ayetMeal = ayniGunMu ? oku("widget_ayet_meal", varsayilan: gunlukAyet.meal(dil)) : gunlukAyet.meal(dil)
        let ayetKaynak = ayniGunMu ? oku("widget_ayet_kaynak", varsayilan: gunlukAyet.kaynak(dil)) : gunlukAyet.kaynak(dil)

        let hadisBaslik = ayniGunMu ? oku("widget_hadis_baslik", varsayilan: varsayilanHadisBaslik) : varsayilanHadisBaslik
        let hadisArapca = ayniGunMu ? oku("widget_hadis_arapca", varsayilan: gunlukHadis.arapca) : gunlukHadis.arapca
        let hadisMeal = ayniGunMu ? oku("widget_hadis_meal", varsayilan: gunlukHadis.meal(dil)) : gunlukHadis.meal(dil)
        let hadisKaynak = ayniGunMu ? oku("widget_hadis_kaynak", varsayilan: gunlukHadis.kaynak(dil)) : gunlukHadis.kaynak(dil)

        return VaktiHuzurEntry(
            date: entryDate,
            hedefTarih: canliSiradaki.hedefTarih,
            konum: oku("widget_konum", varsayilan: "İstanbul"),
            hicriTarih: oku("widget_hicri_tarih", varsayilan: "Diyanet Namaz Vakitleri"),
            siradakiVakit: canliSiradaki.baslik,
            siradakiVakitKisa: canliSiradaki.kisaAd,
            siradakiVakitSaat: canliSiradaki.saat,
            mevcutVakitEtiket: canliSiradaki.mevcutEtiket,
            kalanSure: canliSiradaki.kalanMetin,
            imsak: imsak,
            gunes: gunes,
            ogle: ogle,
            ikindi: ikindi,
            aksam: aksam,
            yatsi: yatsi,
            etImsak: etImsak,
            etGunes: etGunes,
            etOgle: etOgle,
            etIkindi: etIkindi,
            etAksam: etAksam,
            etYatsi: etYatsi,
            ayetBaslik: ayetBaslik,
            ayetArapca: ayetArapca,
            ayetMeal: ayetMeal,
            ayetKaynak: ayetKaynak,
            hadisBaslik: hadisBaslik,
            hadisArapca: hadisArapca,
            hadisMeal: hadisMeal,
            hadisKaynak: hadisKaynak,
            zikirArapca: oku("widget_zikir_arapca", varsayilan: "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ"),
            zikirOkunus: oku("widget_zikir_okunus", varsayilan: "Sübhânallâhi ve bi-hamdihî"),
            zikirAnlam: oku("widget_zikir_anlam", varsayilan: "“Allah’ı hamd ile noksan sıfatlardan tenzih ederim.”"),
            zikirSayac: oku("widget_zikir_sayac", varsayilan: "33 / 100")
        )
    }

    private func ornekEntry(for refDate: Date) -> VaktiHuzurEntry {
        let dayOfYear = Calendar.current.ordinality(of: .day, in: .year, for: refDate) ?? 1
        let ayet = kGunlukAyetHavuzu[dayOfYear % kGunlukAyetHavuzu.count]
        let hadis = kGunlukHadisHavuzu[dayOfYear % kGunlukHadisHavuzu.count]
        return VaktiHuzurEntry(
            date: refDate,
            hedefTarih: refDate.addingTimeInterval(5040),
            konum: "İstanbul",
            hicriTarih: "14 Cemâziyelevvel 1448",
            siradakiVakit: "Sıradaki: Akşam",
            siradakiVakitKisa: "Akşam",
            siradakiVakitSaat: "18:24",
            mevcutVakitEtiket: "Şu an: İkindi",
            kalanSure: "01s 24dk",
            imsak: "05:48",
            gunes: "07:14",
            ogle: "12:56",
            ikindi: "15:52",
            aksam: "18:24",
            yatsi: "19:44",
            etImsak: "İmsak",
            etGunes: "Güneş",
            etOgle: "Öğle",
            etIkindi: "İkindi",
            etAksam: "Akşam",
            etYatsi: "Yatsı",
            ayetBaslik: "Vakt-i Beraat • Günün Ayeti",
            ayetArapca: ayet.arapca,
            ayetMeal: ayet.tr,
            ayetKaynak: ayet.kaynakTr,
            hadisBaslik: "Vakt-i Beraat • Günün Hadisi",
            hadisArapca: hadis.arapca,
            hadisMeal: hadis.tr,
            hadisKaynak: hadis.kaynakTr,
            zikirArapca: "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ",
            zikirOkunus: "Sübhânallâhi ve bi-hamdihî",
            zikirAnlam: "“Allah’ı hamd ile noksan sıfatlardan tenzih ederim.”",
            zikirSayac: "33 / 100"
        )
    }
}

// MARK: - Ortak Zümrüt & Altın Tema Renkleri
private let zumrutKoyu = Color(red: 0.04, green: 0.13, blue: 0.09)
private let zumrutOrta = Color(red: 0.07, green: 0.21, blue: 0.15)
private let vurguAltin = Color(red: 0.85, green: 0.71, blue: 0.31)
private let yumusakAltin = Color(red: 0.95, green: 0.89, blue: 0.71)
private let naneBeyaz = Color(red: 0.72, green: 0.83, blue: 0.77)

// MARK: - Canlı Sistem Zamanlayıcısı: Text(targetPrayerDate, style: .timer)
@ViewBuilder
private func canliGeriSayimMetni(_ entry: VaktiHuzurEntry) -> some View {
    Text(max(entry.hedefTarih, entry.date.addingTimeInterval(1)), style: .timer)
        .monospacedDigit()
}

// MARK: - iOS 17+ containerBackground Uyumluluk Eklentisi
extension View {
    @ViewBuilder
    func vaktiHuzurWidgetArkaPlan() -> some View {
        let grad = LinearGradient(
            gradient: Gradient(colors: [zumrutOrta, zumrutKoyu]),
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        if #available(iOSApplicationExtension 17.0, *) {
            self.containerBackground(for: .widget) {
                grad
            }
        } else {
            self.background(grad)
        }
    }

    @ViewBuilder
    func vaktiHuzurKilitEkraniArkaPlan() -> some View {
        if #available(iOSApplicationExtension 17.0, *) {
            self.containerBackground(for: .widget) {
                Color.clear
            }
        } else {
            self
        }
    }
}

extension WidgetConfiguration {
    func vaktiHuzurKenarBosluksuz() -> some WidgetConfiguration {
        if #available(iOSApplicationExtension 17.0, *) {
            return self.contentMarginsDisabled()
        } else {
            return self
        }
    }
}

// ============================================================================
// 1. GÜNLÜK NAMAZ VAKİTLERİ WİDGETI (ANA EKRAN + KİLİT EKRANI CANLI SAYAÇ)
// ============================================================================
struct VaktiHuzurNamazWidgetView: View {
    var entry: VaktiHuzurProvider.Entry
    @Environment(\.widgetFamily) var family

    var body: some View {
        if #available(iOSApplicationExtension 16.0, *) {
            switch family {
            case .accessoryRectangular:
                VStack(alignment: .leading, spacing: 2) {
                    Text("Vakt-i Beraat • \(entry.konum)")
                        .font(.system(size: 11, weight: .bold))
                        .lineLimit(1)
                    Text(entry.siradakiVakit)
                        .font(.system(size: 12, weight: .semibold))
                        .lineLimit(1)
                    HStack(spacing: 4) {
                        Text("Kalan:")
                            .font(.system(size: 11, weight: .medium))
                        canliGeriSayimMetni(entry)
                            .font(.system(size: 11.5, weight: .bold))
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .vaktiHuzurKilitEkraniArkaPlan()

            case .accessoryInline:
                Text("\(entry.siradakiVakitKisa) • \(Text(max(entry.hedefTarih, entry.date.addingTimeInterval(1)), style: .timer))")
                    .vaktiHuzurKilitEkraniArkaPlan()

            case .accessoryCircular:
                VStack(spacing: 1) {
                    Text(entry.siradakiVakitKisa)
                        .font(.system(size: 9, weight: .semibold))
                        .lineLimit(1)
                    canliGeriSayimMetni(entry)
                        .font(.system(size: 10, weight: .bold))
                        .minimumScaleFactor(0.65)
                        .multilineTextAlignment(.center)
                }
                .vaktiHuzurKilitEkraniArkaPlan()

            case .systemSmall:
                kucukNamazGorunumu

            default:
                ortaNamazGorunumu
            }
        } else {
            switch family {
            case .systemSmall:
                kucukNamazGorunumu
            default:
                ortaNamazGorunumu
            }
        }
    }

    private var kucukNamazGorunumu: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(entry.konum)
                .font(.system(size: 11.5, weight: .bold))
                .foregroundColor(vurguAltin)
                .lineLimit(1)

            Spacer(minLength: 0)

            Text(entry.siradakiVakit)
                .font(.system(size: 13.5, weight: .bold))
                .foregroundColor(.white)
                .lineLimit(1)

            canliGeriSayimMetni(entry)
                .font(.system(size: 20, weight: .heavy))
                .foregroundColor(yumusakAltin)
                .lineLimit(1)

            Spacer(minLength: 0)

            Text(entry.hicriTarih)
                .font(.system(size: 9.5))
                .foregroundColor(naneBeyaz)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .vaktiHuzurWidgetArkaPlan()
    }

    private var ortaNamazGorunumu: some View {
        VStack(spacing: 8) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Vakt-i Beraat • \(entry.konum)")
                        .font(.system(size: 12.5, weight: .bold))
                        .foregroundColor(yumusakAltin)
                        .lineLimit(1)
                    Text(entry.hicriTarih)
                        .font(.system(size: 10))
                        .foregroundColor(naneBeyaz)
                        .lineLimit(1)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text(entry.siradakiVakit)
                        .font(.system(size: 10.5, weight: .bold))
                        .foregroundColor(vurguAltin)
                        .lineLimit(1)
                    canliGeriSayimMetni(entry)
                        .font(.system(size: 11.5, weight: .bold))
                        .foregroundColor(.white)
                        .lineLimit(1)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(vurguAltin.opacity(0.18))
                .cornerRadius(8)
            }

            HStack(spacing: 4) {
                vakitKutusu(ad: entry.etImsak, saat: entry.imsak)
                vakitKutusu(ad: entry.etGunes, saat: entry.gunes)
                vakitKutusu(ad: entry.etOgle, saat: entry.ogle)
                vakitKutusu(ad: entry.etIkindi, saat: entry.ikindi)
                vakitKutusu(ad: entry.etAksam, saat: entry.aksam)
                vakitKutusu(ad: entry.etYatsi, saat: entry.yatsi)
            }
        }
        .padding(12)
        .vaktiHuzurWidgetArkaPlan()
    }

    private func vakitKutusu(ad: String, saat: String) -> some View {
        let aktifMi = entry.siradakiVakit.localizedCaseInsensitiveContains(ad)
        return VStack(spacing: 2) {
            Text(ad)
                .font(.system(size: 9.5, weight: aktifMi ? .bold : .regular))
                .foregroundColor(aktifMi ? vurguAltin : naneBeyaz)
                .lineLimit(1)
            Text(saat)
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(aktifMi ? .white : yumusakAltin)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 4)
        .background(aktifMi ? vurguAltin.opacity(0.22) : Color.clear)
        .cornerRadius(6)
    }
}

// ============================================================================
// 2. GÜNÜN AYETİ WİDGETI (HER GECE 00:00'DA OTOMATİK YENİLENİR)
// ============================================================================
struct VaktiHuzurAyetWidgetView: View {
    var entry: VaktiHuzurProvider.Entry
    @Environment(\.widgetFamily) var family

    var body: some View {
        if #available(iOSApplicationExtension 16.0, *) {
            switch family {
            case .accessoryRectangular:
                VStack(alignment: .leading, spacing: 2) {
                    Text(entry.ayetBaslik)
                        .font(.system(size: 10.5, weight: .bold))
                        .lineLimit(1)
                    Text(entry.ayetMeal)
                        .font(.system(size: 11))
                        .lineLimit(2)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .vaktiHuzurKilitEkraniArkaPlan()
            default:
                ayetAnaGorunum
            }
        } else {
            ayetAnaGorunum
        }
    }

    private var ayetAnaGorunum: some View {
        VStack(alignment: .center, spacing: 6) {
            HStack {
                Text(entry.ayetBaslik)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(vurguAltin)
                    .lineLimit(1)
                Spacer()
                Text(entry.ayetKaynak)
                    .font(.system(size: 9.5, weight: .semibold))
                    .foregroundColor(yumusakAltin)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
            Text(entry.ayetArapca)
                .font(.system(size: 14.5, weight: .bold))
                .foregroundColor(yumusakAltin)
                .multilineTextAlignment(.center)
                .lineLimit(1)
            Text(entry.ayetMeal)
                .font(.system(size: 11.5, weight: .medium))
                .foregroundColor(.white)
                .multilineTextAlignment(.center)
                .lineLimit(3)
            Spacer(minLength: 0)
        }
        .padding(13)
        .vaktiHuzurWidgetArkaPlan()
    }
}

// ============================================================================
// 3. GÜNÜN HADİSİ WİDGETI (HER GECE 00:00'DA OTOMATİK YENİLENİR)
// ============================================================================
struct VaktiHuzurHadisWidgetView: View {
    var entry: VaktiHuzurProvider.Entry
    @Environment(\.widgetFamily) var family

    var body: some View {
        if #available(iOSApplicationExtension 16.0, *) {
            switch family {
            case .accessoryRectangular:
                VStack(alignment: .leading, spacing: 2) {
                    Text(entry.hadisBaslik)
                        .font(.system(size: 10.5, weight: .bold))
                        .lineLimit(1)
                    Text(entry.hadisMeal)
                        .font(.system(size: 11))
                        .lineLimit(2)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .vaktiHuzurKilitEkraniArkaPlan()
            default:
                hadisAnaGorunum
            }
        } else {
            hadisAnaGorunum
        }
    }

    private var hadisAnaGorunum: some View {
        VStack(alignment: .center, spacing: 6) {
            HStack {
                Text(entry.hadisBaslik)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(vurguAltin)
                    .lineLimit(1)
                Spacer()
                Text(entry.hadisKaynak)
                    .font(.system(size: 9.5, weight: .semibold))
                    .foregroundColor(yumusakAltin)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
            Text(entry.hadisArapca)
                .font(.system(size: 13.5, weight: .bold))
                .foregroundColor(yumusakAltin)
                .lineLimit(1)
            Text(entry.hadisMeal)
                .font(.system(size: 11.5, weight: .medium))
                .foregroundColor(.white)
                .multilineTextAlignment(.center)
                .lineLimit(3)
            Spacer(minLength: 0)
        }
        .padding(13)
        .vaktiHuzurWidgetArkaPlan()
    }
}

// ============================================================================
// 4. KİLİT EKRANI & SIRADAKİ VAKİT CANLI GERİ SAYIM WİDGETI
// ============================================================================
struct VaktiHuzurSiradakiWidgetView: View {
    var entry: VaktiHuzurProvider.Entry
    @Environment(\.widgetFamily) var family

    var body: some View {
        if #available(iOSApplicationExtension 16.0, *) {
            switch family {
            case .accessoryRectangular:
                VStack(alignment: .leading, spacing: 3) {
                    Text("Vakt-i Beraat • \(entry.konum)")
                        .font(.system(size: 10.5, weight: .semibold))
                        .lineLimit(1)
                    Text(entry.siradakiVakit)
                        .font(.system(size: 13, weight: .bold))
                        .lineLimit(1)
                    HStack(spacing: 4) {
                        Text("Kalan:")
                            .font(.system(size: 11.5, weight: .semibold))
                        canliGeriSayimMetni(entry)
                            .font(.system(size: 12, weight: .bold))
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .vaktiHuzurKilitEkraniArkaPlan()

            case .accessoryInline:
                Text("\(entry.siradakiVakitKisa) • \(Text(max(entry.hedefTarih, entry.date.addingTimeInterval(1)), style: .timer))")
                    .vaktiHuzurKilitEkraniArkaPlan()

            case .accessoryCircular:
                VStack(spacing: 1) {
                    Text(entry.siradakiVakitKisa)
                        .font(.system(size: 9, weight: .semibold))
                        .lineLimit(1)
                    canliGeriSayimMetni(entry)
                        .font(.system(size: 10, weight: .bold))
                        .minimumScaleFactor(0.65)
                        .multilineTextAlignment(.center)
                }
                .vaktiHuzurKilitEkraniArkaPlan()

            default:
                siradakiAnaEkranGorunumu
            }
        } else {
            siradakiAnaEkranGorunumu
        }
    }

    private var siradakiAnaEkranGorunumu: some View {
        VStack(spacing: 6) {
            Text(entry.konum)
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(vurguAltin)
                .lineLimit(1)
            Spacer(minLength: 0)
            Text(entry.siradakiVakit)
                .font(.system(size: 13.5, weight: .bold))
                .foregroundColor(.white)
                .lineLimit(1)
            canliGeriSayimMetni(entry)
                .font(.system(size: 22, weight: .heavy))
                .foregroundColor(yumusakAltin)
                .lineLimit(1)
            Spacer(minLength: 0)
            Text("Vaktine Kalan Süre • Diyanet")
                .font(.system(size: 9.5, weight: .medium))
                .foregroundColor(naneBeyaz)
        }
        .padding(12)
        .vaktiHuzurWidgetArkaPlan()
    }
}

// ============================================================================
// 5. GÜNLÜK ZİKİR WİDGETI
// ============================================================================
struct VaktiHuzurZikirWidgetView: View {
    var entry: VaktiHuzurProvider.Entry

    var body: some View {
        VStack(spacing: 5) {
            HStack {
                Text("Günlük Zikir")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(vurguAltin)
                Spacer()
                Text(entry.zikirSayac)
                    .font(.system(size: 10.5, weight: .bold))
                    .foregroundColor(yumusakAltin)
            }
            Spacer(minLength: 0)
            Text(entry.zikirArapca)
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(yumusakAltin)
                .lineLimit(1)
            Text(entry.zikirOkunus)
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(vurguAltin)
                .lineLimit(1)
            Text(entry.zikirAnlam)
                .font(.system(size: 10))
                .foregroundColor(.white.opacity(0.9))
                .lineLimit(2)
                .multilineTextAlignment(.center)
            Spacer(minLength: 0)
        }
        .padding(12)
        .vaktiHuzurWidgetArkaPlan()
    }
}

// ============================================================================
// 6. KOMPAKT KARMA WİDGET (NAMAZ VAKTİ + GÜNÜN KISA AYETİ)
// ============================================================================
struct VaktiHuzurKarmaWidgetView: View {
    var entry: VaktiHuzurProvider.Entry

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 1) {
                    Text("\(entry.konum) • \(entry.mevcutVakitEtiket)")
                        .font(.system(size: 9.5, weight: .medium))
                        .foregroundColor(naneBeyaz)
                        .lineLimit(1)
                    Text("\(entry.siradakiVakitKisa) • \(entry.siradakiVakitSaat)")
                        .font(.system(size: 13.5, weight: .bold))
                        .foregroundColor(yumusakAltin)
                        .lineLimit(1)
                }
                Spacer(minLength: 6)
                canliGeriSayimMetni(entry)
                    .font(.system(size: 13, weight: .heavy))
                    .foregroundColor(.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(vurguAltin.opacity(0.24))
                    .cornerRadius(8)
            }

            Rectangle()
                .fill(vurguAltin.opacity(0.28))
                .frame(height: 1)

            Text(entry.ayetMeal)
                .font(.system(size: 11.5, weight: .medium))
                .foregroundColor(.white)
                .lineLimit(2)

            HStack {
                Spacer()
                Text(entry.ayetKaynak)
                    .font(.system(size: 9.5, weight: .bold))
                    .foregroundColor(vurguAltin)
                    .lineLimit(1)
            }
        }
        .padding(12)
        .vaktiHuzurWidgetArkaPlan()
    }
}

// ============================================================================
// 7. MİNİ KOMPAKT NAMAZ VAKTİ & GERİ SAYIM WİDGETI
// ============================================================================
struct VaktiHuzurMiniWidgetView: View {
    var entry: VaktiHuzurProvider.Entry
    @Environment(\.widgetFamily) var family

    var body: some View {
        if #available(iOSApplicationExtension 16.0, *) {
            switch family {
            case .accessoryInline:
                Text("\(entry.siradakiVakitKisa) \(entry.siradakiVakitSaat) • \(Text(max(entry.hedefTarih, entry.date.addingTimeInterval(1)), style: .timer))")
                    .vaktiHuzurKilitEkraniArkaPlan()
            case .accessoryCircular:
                VStack(spacing: 1) {
                    Text(entry.siradakiVakitKisa)
                        .font(.system(size: 9, weight: .bold))
                        .lineLimit(1)
                    canliGeriSayimMetni(entry)
                        .font(.system(size: 10, weight: .heavy))
                        .minimumScaleFactor(0.65)
                }
                .vaktiHuzurKilitEkraniArkaPlan()
            case .accessoryRectangular:
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(entry.siradakiVakitKisa) • \(entry.siradakiVakitSaat)")
                        .font(.system(size: 12, weight: .bold))
                        .lineLimit(1)
                    canliGeriSayimMetni(entry)
                        .font(.system(size: 13.5, weight: .heavy))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .vaktiHuzurKilitEkraniArkaPlan()
            default:
                miniKareGorunum
            }
        } else {
            miniKareGorunum
        }
    }

    private var miniKareGorunum: some View {
        VStack(spacing: 5) {
            Text(entry.konum.components(separatedBy: "/").first?.trimmingCharacters(in: .whitespaces) ?? entry.konum)
                .font(.system(size: 10.5, weight: .bold))
                .foregroundColor(naneBeyaz)
                .lineLimit(1)
            Spacer(minLength: 0)
            Text("\(entry.siradakiVakitKisa) • \(entry.siradakiVakitSaat)")
                .font(.system(size: 13.5, weight: .bold))
                .foregroundColor(.white)
                .lineLimit(1)
            canliGeriSayimMetni(entry)
                .font(.system(size: 21, weight: .heavy))
                .foregroundColor(vurguAltin)
                .minimumScaleFactor(0.75)
                .lineLimit(1)
            Spacer(minLength: 0)
            Text(entry.mevcutVakitEtiket)
                .font(.system(size: 9.5, weight: .bold))
                .foregroundColor(yumusakAltin)
                .padding(.horizontal, 8)
                .padding(.vertical, 2)
                .background(vurguAltin.opacity(0.2))
                .cornerRadius(6)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(11)
        .vaktiHuzurWidgetArkaPlan()
    }
}

@main
struct VaktiHuzurWidgetBundle: WidgetBundle {
    var body: some Widget {
        VaktiHuzurNamazWidget()
        VaktiHuzurKarmaWidget()
        VaktiHuzurMiniWidget()
        VaktiHuzurAyetWidget()
        VaktiHuzurHadisWidget()
        VaktiHuzurSiradakiWidget()
        VaktiHuzurZikirWidget()
    }
}

struct VaktiHuzurKarmaWidget: Widget {
    let kind: String = "VaktiHuzurKarmaWidget"
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: VaktiHuzurProvider()) { entry in
            VaktiHuzurKarmaWidgetView(entry: entry)
        }
        .configurationDisplayName("Vakt-i Beraat: Karma (Vakit + Ayet)")
        .description("Üstte sıradaki namaz vakti ve canlı geri sayım, altta günün kısa ayetini tek kutuda gösterir.")
        .supportedFamilies([.systemMedium, .systemSmall])
        .vaktiHuzurKenarBosluksuz()
    }
}

struct VaktiHuzurMiniWidget: Widget {
    let kind: String = "VaktiHuzurMiniWidget"
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: VaktiHuzurProvider()) { entry in
            VaktiHuzurMiniWidgetView(entry: entry)
        }
        .configurationDisplayName("Vakt-i Beraat: Mini Vakit Sayacı")
        .description("Ana ekranda az yer kaplayan sade namaz vakti ve canlı geri sayım widget’ı.")
        .supportedFamilies(desteklenenAilelerMini())
        .vaktiHuzurKenarBosluksuz()
    }

    private func desteklenenAilelerMini() -> [WidgetFamily] {
        if #available(iOSApplicationExtension 16.0, *) {
            return [.systemSmall, .accessoryRectangular, .accessoryInline, .accessoryCircular]
        } else {
            return [.systemSmall]
        }
    }
}

struct VaktiHuzurNamazWidget: Widget {
    let kind: String = "VaktiHuzurNamazWidget"
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: VaktiHuzurProvider()) { entry in
            VaktiHuzurNamazWidgetView(entry: entry)
        }
        .configurationDisplayName("Vakt-i Beraat: Günlük Vakitler & Sayaç")
        .description("Zümrüt yeşili ve altın sarısı temada tüm namaz vakitlerini ve canlı geri sayımı gösterir.")
        .supportedFamilies(desteklenenAilelerNamaz())
        .vaktiHuzurKenarBosluksuz()
    }

    private func desteklenenAilelerNamaz() -> [WidgetFamily] {
        if #available(iOSApplicationExtension 16.0, *) {
            return [.systemSmall, .systemMedium, .accessoryRectangular, .accessoryInline, .accessoryCircular]
        } else {
            return [.systemSmall, .systemMedium]
        }
    }
}

struct VaktiHuzurAyetWidget: Widget {
    let kind: String = "VaktiHuzurAyetWidget"
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: VaktiHuzurProvider()) { entry in
            VaktiHuzurAyetWidgetView(entry: entry)
        }
        .configurationDisplayName("Vakt-i Beraat: Günün Ayeti")
        .description("Her gece 00:00'da otomatik değişen seçkin Kur’an ayetini Arapça ve mealiyle gösterir.")
        .supportedFamilies(desteklenenAilelerAyet())
        .vaktiHuzurKenarBosluksuz()
    }

    private func desteklenenAilelerAyet() -> [WidgetFamily] {
        if #available(iOSApplicationExtension 16.0, *) {
            return [.systemSmall, .systemMedium, .accessoryRectangular]
        } else {
            return [.systemSmall, .systemMedium]
        }
    }
}

struct VaktiHuzurHadisWidget: Widget {
    let kind: String = "VaktiHuzurHadisWidget"
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: VaktiHuzurProvider()) { entry in
            VaktiHuzurHadisWidgetView(entry: entry)
        }
        .configurationDisplayName("Vakt-i Beraat: Günün Hadisi")
        .description("Her gece 00:00'da otomatik değişen sahih hadis-i şerifi Arapça ve tercümesiyle gösterir.")
        .supportedFamilies(desteklenenAilelerHadis())
        .vaktiHuzurKenarBosluksuz()
    }

    private func desteklenenAilelerHadis() -> [WidgetFamily] {
        if #available(iOSApplicationExtension 16.0, *) {
            return [.systemSmall, .systemMedium, .accessoryRectangular]
        } else {
            return [.systemSmall, .systemMedium]
        }
    }
}

struct VaktiHuzurSiradakiWidget: Widget {
    let kind: String = "VaktiHuzurSiradakiWidget"
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: VaktiHuzurProvider()) { entry in
            VaktiHuzurSiradakiWidgetView(entry: entry)
        }
        .configurationDisplayName("Vakt-i Beraat: Kilit Ekranı & Sıradaki Vakit")
        .description("Kilit ekranında ve ana ekranda sıradaki vakti ve canlı geri sayımı gösterir.")
        .supportedFamilies(desteklenenAilelerSiradaki())
        .vaktiHuzurKenarBosluksuz()
    }

    private func desteklenenAilelerSiradaki() -> [WidgetFamily] {
        if #available(iOSApplicationExtension 16.0, *) {
            return [.systemSmall, .accessoryRectangular, .accessoryInline, .accessoryCircular]
        } else {
            return [.systemSmall]
        }
    }
}

struct VaktiHuzurZikirWidget: Widget {
    let kind: String = "VaktiHuzurZikirWidget"
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: VaktiHuzurProvider()) { entry in
            VaktiHuzurZikirWidgetView(entry: entry)
        }
        .configurationDisplayName("Vakt-i Beraat: Günlük Zikir")
        .description("Günün zikrini ve tesbih sayacını gösterir.")
        .supportedFamilies([.systemSmall, .systemMedium])
        .vaktiHuzurKenarBosluksuz()
    }
}
