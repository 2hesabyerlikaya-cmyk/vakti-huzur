package com.berat.vaktiberaat

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.os.Build
import es.antonborri.home_widget.HomeWidgetPlugin
import org.json.JSONObject
import java.util.Calendar
import java.util.Locale
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicLong
import kotlin.math.abs

data class GunlukMetin(
    val arapca: String,
    val tr: String,
    val en: String,
    val de: String,
    val fr: String,
    val kaynakTr: String,
    val kaynakEn: String,
    val kaynakDe: String,
    val kaynakFr: String
) {
    fun meal(dil: String): String = when (dil.uppercase()) {
        "EN" -> en
        "DE" -> de
        "FR" -> fr
        "AR" -> arapca
        else -> tr
    }

    fun kaynak(dil: String): String = when (dil.uppercase()) {
        "EN" -> kaynakEn
        "DE" -> kaynakDe
        "FR" -> kaynakFr
        else -> kaynakTr
    }
}

data class GunlukVakitSeti(
    val imsak: String,
    val gunes: String,
    val ogle: String,
    val ikindi: String,
    val aksam: String,
    val yatsi: String
)

data class SiradakiVakitBilgisi(
    val baslik: String,
    val siradakiVakitKey: String,
    val siradakiVakitAd: String,
    val siradakiVakitSaat: String,
    val mevcutVakitAd: String,
    val mevcutVakitEtiket: String,
    val gunlukVakitler: GunlukVakitSeti,
    val kalanMs: Long,
    val hedefEpochMs: Long,
    val kalanMetin: String
)

object VaktiBeraatWidgetHelper {
    const val ACTION_WIDGET_TICK = "com.berat.vaktiberaat.ACTION_WIDGET_TICK"
    const val ACTION_WIDGET_PRAYER_TRANSITION = "com.berat.vaktiberaat.ACTION_WIDGET_PRAYER_TRANSITION"
    const val ACTION_WIDGET_MIDNIGHT_REFRESH = "com.berat.vaktiberaat.ACTION_WIDGET_MIDNIGHT_REFRESH"
    const val ACTION_WIDGET_HEARTBEAT = "com.berat.vaktiberaat.ACTION_WIDGET_HEARTBEAT"

    private const val REQ_PRAYER_TRANSITION = 8001
    private const val REQ_MIDNIGHT_REFRESH = 8002
    private const val REQ_HEARTBEAT = 8003
    private const val MIN_GUNCELLEME_ARALIGI_MS = 2_500L
    private const val MIN_PLANLAMA_ARALIGI_MS = 15_000L

    private val arkaPlanExecutor = Executors.newSingleThreadExecutor()
    private val sonGuncellemeMs = AtomicLong(0L)
    private val sonPlanlamaMs = AtomicLong(0L)

    private val emojiler = listOf("✨", "☪️", "☪", "⏳", "📿", "🕌", "🔊")

    val ayetHavuzu = listOf(
        GunlukMetin(
            arapca = "أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ",
            tr = "“Biliniz ki, kalpler ancak Allah’ı anmakla (zikirle) huzur bulur.”",
            en = "“Unquestionably, by the remembrance of Allah do hearts find rest.”",
            de = "„Wahrlich, im Gedenken Allahs finden die Herzen Ruhe.“",
            fr = "« N’est-ce point par l’évocation d’Allah que se tranquillisent les cœurs ? »",
            kaynakTr = "Ra’d Suresi, 28. Ayet",
            kaynakEn = "Surah Ar-Ra’d, 28",
            kaynakDe = "Sure Ar-Ra’d, Vers 28",
            kaynakFr = "Sourate Ar-Ra’d, 28"
        ),
        GunlukMetin(
            arapca = "فَإِنَّ مَعَ الْعُسْرِ يُسْرًا ۝ إِنَّ مَعَ الْعُسْرِ يُسْرًا",
            tr = "“Şüphesiz güçlükle beraber bir kolaylık vardır. Gerçekten, güçlükle beraber bir kolaylık vardır.”",
            en = "“For indeed, with hardship comes ease. Indeed, with hardship comes ease.”",
            de = "„Wahrlich, mit der Erschwernis ist Erleichterung. Wahrlich, mit der Erschwernis ist Erleichterung.“",
            fr = "« Car vraiment, avec la difficulté il y a une facilité. Oui, avec la difficulté il y a une facilité. »",
            kaynakTr = "İnşirah Suresi, 5-6. Ayetler",
            kaynakEn = "Surah Ash-Sharh, 5-6",
            kaynakDe = "Sure Asch-Scharh, 5-6",
            kaynakFr = "Sourate Ach-Charh, 5-6"
        ),
        GunlukMetin(
            arapca = "يَا أَيُّهَا الَّذِينَ آمَنُوا اسْتَعِينُوا بِالصَّبْرِ وَالصَّلَاةِ إِنَّ اللَّهَ مَعَ الصَّابِرِينَ",
            tr = "“Ey iman edenler! Sabır ve namaz ile Allah’tan yardım dileyin. Şüphesiz Allah sabredenlerle beraberdir.”",
            en = "“O you who have believed, seek help through patience and prayer. Indeed, Allah is with the patient.”",
            de = "„O die ihr glaubt, sucht Hilfe in der Geduld und im Gebet! Gewiss, Allah ist mit den Standhaften.“",
            fr = "« Ô les croyants ! Cherchez secours dans l’endurance et la Salât. Car Allah est avec les endurants. »",
            kaynakTr = "Bakara Suresi, 153. Ayet",
            kaynakEn = "Surah Al-Baqarah, 153",
            kaynakDe = "Sure Al-Baqara, Vers 153",
            kaynakFr = "Sourate Al-Baqara, 153"
        ),
        GunlukMetin(
            arapca = "لَا يُكَلِّفُ اللَّهُ نَفْسًا إِلَّا وُسْعَهَا",
            tr = "“Allah hiçbir kimseye gücünün yettiğinden başkasını yüklemez.”",
            en = "“Allah does not charge a soul except within its capacity.”",
            de = "„Allah erlegt keiner Seele mehr auf, als sie zu leisten vermag.“",
            fr = "« Allah n’impose à aucune âme une charge supérieure à sa capacité. »",
            kaynakTr = "Bakara Suresi, 286. Ayet",
            kaynakEn = "Surah Al-Baqarah, 286",
            kaynakDe = "Sure Al-Baqara, Vers 286",
            kaynakFr = "Sourate Al-Baqara, 286"
        ),
        GunlukMetin(
            arapca = "وَإِذَا سَأَلَكَ عِبَادِي عَنِّي فَإِنِّي قَرِيبٌ أُجِيبُ دَعْوَةَ الدَّاعِ إِذَا دَعَانِ",
            tr = "“Kullarım beni senden sorarlarsa, bilsinler ki gerçekten ben onlara çok yakınım. Bana dua edince dua edenin duasına icabet ederim.”",
            en = "“When My servants ask you concerning Me, indeed I am near. I respond to the invocation of the supplicant.”",
            de = "„Und wenn Meine Diener dich nach Mir fragen, so bin Ich nahe; Ich antworte dem Ruf des Bittenden, wenn er Mich anruft.“",
            fr = "« Et quand Mes serviteurs t’interrogent sur Moi, alors Je suis tout proche : Je réponds à l’appel de celui qui Me prie. »",
            kaynakTr = "Bakara Suresi, 186. Ayet",
            kaynakEn = "Surah Al-Baqarah, 186",
            kaynakDe = "Sure Al-Baqara, Vers 186",
            kaynakFr = "Sourate Al-Baqara, 186"
        ),
        GunlukMetin(
            arapca = "وَمَنْ يَتَّقِ اللَّهَ يَجْعَلْ لَهُ مَخْرَجًا ۝ وَيَرْزُقْهُ مِنْ حَيْثُ لَا يَحْتَسِبُ",
            tr = "“Kim Allah’tan korkup sakınırsa, Allah ona bir çıkış yolu ihsan eder ve onu ummadığı yerden rızıklandırır.”",
            en = "“Whoever fears Allah, He will make for him a way out and provide for him from where he does not expect.”",
            de = "„Und wer Allah fürchtet, dem schafft Er einen Ausweg und versorgt ihn, von wo er nicht damit rechnet.“",
            fr = "« Et quiconque craint Allah, Il lui donnera une issue favorable, et lui accordera Ses dons par des moyens insoupçonnés. »",
            kaynakTr = "Talâk Suresi, 2-3. Ayetler",
            kaynakEn = "Surah At-Talaq, 2-3",
            kaynakDe = "Sure At-Talaq, 2-3",
            kaynakFr = "Sourate At-Talaq, 2-3"
        ),
        GunlukMetin(
            arapca = "رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الْآخِرَةِ حَسَنَةً وَقِنَا عَذَابَ النَّارِ",
            tr = "“Rabbimiz! Bize dünyada da iyilik ve güzellik ver, ahirette de iyilik ve güzellik ver; bizi ateş azabından koru.”",
            en = "“Our Lord! Grant us good in this world and good in the Hereafter, and protect us from the Fire.”",
            de = "„Unser Herr, gib uns im Diesseits Gutes und im Jenseits Gutes und bewahre uns vor der Strafe des Feuers!“",
            fr = "« Seigneur ! Accorde-nous belle part ici-bas, et belle part aussi dans l’au-delà ; et protège-nous du châtiment du Feu. »",
            kaynakTr = "Bakara Suresi, 201. Ayet",
            kaynakEn = "Surah Al-Baqarah, 201",
            kaynakDe = "Sure Al-Baqara, Vers 201",
            kaynakFr = "Sourate Al-Baqara, 201"
        ),
        GunlukMetin(
            arapca = "وَمَا تَوْفِيقِي إِلَّا بِاللَّهِ ۚ عَلَيْهِ تَوَكَّلْتُ وَإِلَيْهِ أُنِيبُ",
            tr = "“Başarım ancak Allah’ın yardımı iledir. Ben yalnızca O’na tevekkül ettim ve ancak O’na yöneliyorum.”",
            en = "“And my success is not but through Allah. Upon Him I have relied, and to Him I return.”",
            de = "„Und mein Erfolg liegt nur bei Allah. Auf Ihn verlasse ich mich, und zu Ihm wende ich mich reumütig.“",
            fr = "« Et ma réussite ne dépend que d’Allah. En Lui je place ma confiance, et c’est vers Lui que je reviens repentant. »",
            kaynakTr = "Hûd Suresi, 88. Ayet",
            kaynakEn = "Surah Hud, 88",
            kaynakDe = "Sure Hud, Vers 88",
            kaynakFr = "Sourate Houd, 88"
        ),
        GunlukMetin(
            arapca = "وَقُلْ رَبِّ زِدْنِي عِلْمًا",
            tr = "“De ki: Rabbim! İlmimi ve hikmetimi artır.”",
            en = "“And say: My Lord, increase me in knowledge.”",
            de = "„Und sag: Mein Herr, mehre mein Wissen!“",
            fr = "« Et dis : Ô mon Seigneur, accrois mes connaissances ! »",
            kaynakTr = "Tâhâ Suresi, 114. Ayet",
            kaynakEn = "Surah Ta-Ha, 114",
            kaynakDe = "Sure Ta-Ha, Vers 114",
            kaynakFr = "Sourate Ta-Ha, 114"
        ),
        GunlukMetin(
            arapca = "حَسْبُنَا اللَّهُ وَنِعْمَ الْوَكِيلُ",
            tr = "“Allah bize yeter! O ne güzel vekildir.”",
            en = "“Sufficient for us is Allah, and He is the best Disposer of affairs.”",
            de = "„Allah genügt uns, und wie trefflich ist der Sachwalter!“",
            fr = "« Allah nous suffit ; Il est notre meilleur garant. »",
            kaynakTr = "Âl-i İmrân Suresi, 173. Ayet",
            kaynakEn = "Surah Ali ’Imran, 173",
            kaynakDe = "Sure Al-Imran, Vers 173",
            kaynakFr = "Sourate Al-Imran, 173"
        )
    )

    val hadisHavuzu = listOf(
        GunlukMetin(
            arapca = "إِنَّمَا الأَعْمَالُ بِالنِّيَّاتِ",
            tr = "“Ameller niyetlere göredir; herkes için ancak niyet ettiği şey vardır.”",
            en = "“Actions are judged by intentions, and every person shall have what they intended.”",
            de = "„Die Taten sind entsprechend den Absichten, und jedem Menschen gebührt das, was er beabsichtigt hat.“",
            fr = "« Les actes ne valent que par les intentions, et chacun n’a pour lui que ce qu’il a eu réellement l’intention de faire. »",
            kaynakTr = "Sahih-i Buhârî, İman, 1",
            kaynakEn = "Sahih al-Bukhari, 1",
            kaynakDe = "Sahih al-Buchari, 1",
            kaynakFr = "Sahih al-Boukhari, 1"
        ),
        GunlukMetin(
            arapca = "خَيْرُكُمْ مَنْ تَعَلَّمَ الْقُرْآنَ وَعَلَّمَهُ",
            tr = "“Sizin en hayırlınız, Kur’an’ı öğrenen ve onu başkalarına öğretendir.”",
            en = "“The best among you are those who learn the Qur’an and teach it.”",
            de = "„Der Beste unter euch ist derjenige, der den Koran lernt und ihn lehrt.“",
            fr = "« Le meilleur d’entre vous est celui qui apprend le Coran et l’enseigne. »",
            kaynakTr = "Sahih-i Buhârî, Fedâilü’l-Kur’ân, 21",
            kaynakEn = "Sahih al-Bukhari, 5027",
            kaynakDe = "Sahih al-Buchari, 5027",
            kaynakFr = "Sahih al-Boukhari, 5027"
        ),
        GunlukMetin(
            arapca = "يَسِّرُوا وَلَا تُعَسِّرُوا وَبَشِّرُوا وَلَا تُنَفِّرُوا",
            tr = "“Kolaylaştırınız, zorlaştırmayınız; müjdeleyiniz, nefret ettirmeyiniz.”",
            en = "“Make things easy and do not make them difficult; give glad tidings and do not repel people.”",
            de = "„Erleichtert und erschwert nicht; verkündet frohe Botschaft und schreckt nicht ab.“",
            fr = "« Facilitez les choses et ne les rendez pas difficiles ; annoncez la bonne nouvelle et ne faites pas fuir. »",
            kaynakTr = "Sahih-i Buhârî, İlim, 11",
            kaynakEn = "Sahih al-Bukhari, 69",
            kaynakDe = "Sahih al-Buchari, 69",
            kaynakFr = "Sahih al-Boukhari, 69"
        ),
        GunlukMetin(
            arapca = "الطُّهُورُ شَطْرُ الْإِيمَانِ",
            tr = "“Temizlik imanın yarısıdır; Elhamdülillah mizanı doldurur.”",
            en = "“Cleanliness is half of faith, and Alhamdulillah fills the scale.”",
            de = "„Die Reinheit ist die Hälfte des Glaubens, und Alhamdulillah füllt die Waagschale.“",
            fr = "« La pureté est la moitié de la foi, et Alhamdoulillah remplit la balance. »",
            kaynakTr = "Sahih-i Müslim, Tahâret, 1",
            kaynakEn = "Sahih Muslim, 223",
            kaynakDe = "Sahih Muslim, 223",
            kaynakFr = "Sahih Mouslim, 223"
        ),
        GunlukMetin(
            arapca = "تَبَسُّمُكَ فِي وَجْهِ أَخِيكَ لَكَ صَدَقَةٌ",
            tr = "“Kardeşinin yüzüne tebessüm etmen senin için bir sadakadır.”",
            en = "“Your smiling in the face of your brother is charity for you.”",
            de = "„Dein Lächeln in das Gesicht deines Bruders ist eine Sadaqa (Almosen) für dich.“",
            fr = "« Ton sourire à ton frère est une aumône (Sadaqa) pour toi. »",
            kaynakTr = "Sünen-i Tirmizî, Birr, 36",
            kaynakEn = "Jami at-Tirmidhi, 1956",
            kaynakDe = "Dschami at-Tirmidhi, 1956",
            kaynakFr = "Jami at-Tirmidhi, 1956"
        ),
        GunlukMetin(
            arapca = "مَنْ لَا يَرْحَمْ لَا يُرْحَمْ",
            tr = "“Merhamet etmeyene merhamet olunmaz.”",
            en = "“Whoever does not show mercy will not be shown mercy.”",
            de = "„Wer keine Barmherzigkeit zeigt, dem wird keine Barmherzigkeit erwiesen.“",
            fr = "« Celui qui ne fait pas miséricorde, on ne lui fera pas miséricorde. »",
            kaynakTr = "Sahih-i Buhârî, Edeb, 18",
            kaynakEn = "Sahih al-Bukhari, 5997",
            kaynakDe = "Sahih al-Buchari, 5997",
            kaynakFr = "Sahih al-Boukhari, 5997"
        ),
        GunlukMetin(
            arapca = "الدُّعَاءُ هُوَ الْعِبَادَةُ",
            tr = "“Dua ibadetin ta kendisidir.”",
            en = "“Supplication (Dua) is the essence of worship.”",
            de = "„Das Bittgebet (Dua) ist der Kern des Gottesdienstes.“",
            fr = "« L’invocation (Doua) est l’essence même de l’adoration. »",
            kaynakTr = "Sünen-i Tirmizî, Daavât, 1",
            kaynakEn = "Jami at-Tirmidhi, 3372",
            kaynakDe = "Dschami at-Tirmidhi, 3372",
            kaynakFr = "Jami at-Tirmidhi, 3372"
        )
    )

    fun temizMetin(metin: String?): String {
        if (metin.isNullOrBlank()) return ""
        var s = metin
        for (e in emojiler) {
            s = s?.replace(e, "")
        }
        return s?.trim() ?: ""
    }

    fun oku(prefs: SharedPreferences, key: String, varsayilan: String): String {
        val raw = prefs.getString(key, null)
        val temiz = temizMetin(raw)
        return if (temiz.isNotEmpty()) temiz else temizMetin(varsayilan)
    }

    private fun saatParcala(saat: String): Pair<Int, Int>? {
        val parcalar = saat.trim().split(":")
        if (parcalar.size < 2) return null
        val h = parcalar[0].take(2).toIntOrNull() ?: return null
        val m = parcalar[1].take(2).toIntOrNull() ?: return null
        return Pair(h.coerceIn(0, 23), m.coerceIn(0, 59))
    }

    private fun sureFormatla(farkMs: Long): String {
        val toplamSn = (farkMs / 1000L).coerceAtLeast(0L)
        val saat = toplamSn / 3600L
        val dk = (toplamSn % 3600L) / 60L
        val sn = toplamSn % 60L
        return String.format(Locale.ROOT, "%02d:%02d:%02d", saat, dk, sn)
    }

    private fun isoTarihFormatla(cal: Calendar): String {
        val yil = cal.get(Calendar.YEAR)
        val ay = cal.get(Calendar.MONTH) + 1
        val gun = cal.get(Calendar.DAY_OF_MONTH)
        return String.format(Locale.ROOT, "%04d-%02d-%02d", yil, ay, gun)
    }

    /**
     * Verilen takvim günü için kayıtlı çok günlük (bugün + yarın + 30 günlük) yerel takvimden
     * kesin namaz vakitlerini okur. İnternet veya Flutter motoru kapalıyken bile gün değişiminde
     * otomatik olarak yeni günün gerçek Diyanet vakitlerini döndürür.
     */
    fun gununVakitleriniOku(prefs: SharedPreferences, hedefTakvim: Calendar): GunlukVakitSeti {
        val varsayilan = GunlukVakitSeti(
            imsak = oku(prefs, "widget_imsak", "05:48"),
            gunes = oku(prefs, "widget_gunes", "07:14"),
            ogle = oku(prefs, "widget_ogle", "12:56"),
            ikindi = oku(prefs, "widget_ikindi", "15:52"),
            aksam = oku(prefs, "widget_aksam", "18:24"),
            yatsi = oku(prefs, "widget_yatsi", "19:44")
        )
        val hedefIso = isoTarihFormatla(hedefTakvim)

        // 1. Öncelik: Çok günlük JSON takvimi (widget_gunluk_vakitler_json)
        val rawJson = prefs.getString("widget_gunluk_vakitler_json", null)
        if (!rawJson.isNullOrBlank()) {
            try {
                val root = JSONObject(rawJson)
                val gunObj = root.optJSONObject(hedefIso)
                if (gunObj != null) {
                    val im = temizMetin(gunObj.optString("imsak", ""))
                    val gu = temizMetin(gunObj.optString("gunes", ""))
                    val og = temizMetin(gunObj.optString("ogle", ""))
                    val ik = temizMetin(gunObj.optString("ikindi", ""))
                    val ak = temizMetin(gunObj.optString("aksam", ""))
                    val ya = temizMetin(gunObj.optString("yatsi", ""))
                    if (im.isNotEmpty() && ya.isNotEmpty()) {
                        return GunlukVakitSeti(
                            imsak = im,
                            gunes = if (gu.isNotEmpty()) gu else varsayilan.gunes,
                            ogle = if (og.isNotEmpty()) og else varsayilan.ogle,
                            ikindi = if (ik.isNotEmpty()) ik else varsayilan.ikindi,
                            aksam = if (ak.isNotEmpty()) ak else varsayilan.aksam,
                            yatsi = ya
                        )
                    }
                }
            } catch (_: Exception) {
            }
        }

        // 2. Öncelik: Yarın için doğrudan kaydedilen alanlar (widget_yarin_*)
        val yarinIso = oku(prefs, "widget_yarin_tarih_iso", "")
        if (yarinIso == hedefIso) {
            val yIm = oku(prefs, "widget_yarin_imsak", "")
            val yYa = oku(prefs, "widget_yarin_yatsi", "")
            if (yIm.isNotEmpty() && yYa.isNotEmpty()) {
                return GunlukVakitSeti(
                    imsak = yIm,
                    gunes = oku(prefs, "widget_yarin_gunes", varsayilan.gunes),
                    ogle = oku(prefs, "widget_yarin_ogle", varsayilan.ogle),
                    ikindi = oku(prefs, "widget_yarin_ikindi", varsayilan.ikindi),
                    aksam = oku(prefs, "widget_yarin_aksam", varsayilan.aksam),
                    yatsi = yYa
                )
            }
        }

        return varsayilan
    }

    /**
     * Doğrudan hedef namaz vaktinin zaman damgasını (timestamp) baz alır ve
     * mevcut sistem saatinden (System.currentTimeMillis()) farkını hesaplar.
     * Bugün ve yarının vakitlerini kayıtlı günlük takvimden okuyarak internetsiz / arka planda
     * bile o anki ve sıradaki vakti kesin doğrulukla belirler.
     */
    fun hesaplaSiradakiVakit(prefs: SharedPreferences): SiradakiVakitBilgisi {
        val dil = oku(prefs, "widget_dil", "TR").uppercase()
        val onEk = when (dil) {
            "EN" -> "Next:"
            "DE" -> "Nächstes:"
            "FR" -> "Suivante :"
            else -> "Sıradaki:"
        }
        val suAnOnEk = when (dil) {
            "EN" -> "Now:"
            "DE" -> "Aktuell:"
            "FR" -> "Actuel :"
            else -> "Şu an:"
        }

        val simdiMs = System.currentTimeMillis()
        val simdiTakvim = Calendar.getInstance().apply { timeInMillis = simdiMs }
        val yarinTakvim = (simdiTakvim.clone() as Calendar).apply { add(Calendar.DAY_OF_YEAR, 1) }

        val bugunVakit = gununVakitleriniOku(prefs, simdiTakvim)
        val yarinVakit = gununVakitleriniOku(prefs, yarinTakvim)

        val etImsak = oku(prefs, "widget_etiket_imsak", "İmsak")
        val etGunes = oku(prefs, "widget_etiket_gunes", "Güneş")
        val etOgle = oku(prefs, "widget_etiket_ogle", "Öğle")
        val etIkindi = oku(prefs, "widget_etiket_ikindi", "İkindi")
        val etAksam = oku(prefs, "widget_etiket_aksam", "Akşam")
        val etYatsi = oku(prefs, "widget_etiket_yatsi", "Yatsı")

        val vakitler = listOf(
            Triple("imsak", etImsak, bugunVakit.imsak),
            Triple("gunes", etGunes, bugunVakit.gunes),
            Triple("ogle", etOgle, bugunVakit.ogle),
            Triple("ikindi", etIkindi, bugunVakit.ikindi),
            Triple("aksam", etAksam, bugunVakit.aksam),
            Triple("yatsi", etYatsi, bugunVakit.yatsi)
        )

        for (i in vakitler.indices) {
            val (key, ad, saatStr) = vakitler[i]
            val hm = saatParcala(saatStr) ?: continue
            val hedefTakvim = (simdiTakvim.clone() as Calendar).apply {
                set(Calendar.HOUR_OF_DAY, hm.first)
                set(Calendar.MINUTE, hm.second)
                set(Calendar.SECOND, 0)
                set(Calendar.MILLISECOND, 0)
            }
            val hedefEpochMs = hedefTakvim.timeInMillis
            if (hedefEpochMs > simdiMs) {
                val farkMs = (hedefEpochMs - simdiMs).coerceAtLeast(1000L)
                val mevcutAd = if (i == 0) etYatsi else vakitler[i - 1].second
                return SiradakiVakitBilgisi(
                    baslik = "$onEk $ad ($saatStr)",
                    siradakiVakitKey = key,
                    siradakiVakitAd = ad,
                    siradakiVakitSaat = saatStr,
                    mevcutVakitAd = mevcutAd,
                    mevcutVakitEtiket = "$suAnOnEk $mevcutAd",
                    gunlukVakitler = bugunVakit,
                    kalanMs = farkMs,
                    hedefEpochMs = hedefEpochMs,
                    kalanMetin = sureFormatla(farkMs)
                )
            }
        }

        // Yatsı geçtiyse yarının GERÇEK İmsak saatini kullan
        val yarinImsakStr = yarinVakit.imsak
        val ilkHm = saatParcala(yarinImsakStr) ?: Pair(5, 48)
        val yarinImsakCal = (yarinTakvim.clone() as Calendar).apply {
            set(Calendar.HOUR_OF_DAY, ilkHm.first)
            set(Calendar.MINUTE, ilkHm.second)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }
        val hedefEpochMs = yarinImsakCal.timeInMillis
        val farkMs = (hedefEpochMs - simdiMs).coerceAtLeast(1000L)
        return SiradakiVakitBilgisi(
            baslik = "$onEk $etImsak ($yarinImsakStr)",
            siradakiVakitKey = "imsak",
            siradakiVakitAd = etImsak,
            siradakiVakitSaat = yarinImsakStr,
            mevcutVakitAd = etYatsi,
            mevcutVakitEtiket = "$suAnOnEk $etYatsi",
            gunlukVakitler = bugunVakit,
            kalanMs = farkMs,
            hedefEpochMs = hedefEpochMs,
            kalanMetin = sureFormatla(farkMs)
        )
    }

    fun gunlukAyetGetir(prefs: SharedPreferences): Array<String> {
        val dil = oku(prefs, "widget_dil", "TR")
        val offset = oku(prefs, "widget_offset", "0").toIntOrNull() ?: 0
        val dayOfYear = Calendar.getInstance().get(Calendar.DAY_OF_YEAR)
        val sonSenkronGun = oku(prefs, "widget_son_gun", "0").toIntOrNull() ?: 0

        val varsayilanBaslik = when (dil.uppercase()) {
            "EN" -> "Vakt-i Beraat • Verse of the Day"
            "DE" -> "Vakt-i Beraat • Vers des Tages"
            "FR" -> "Vakt-i Beraat • Verset du Jour"
            else -> "Vakt-i Beraat • Günün Ayeti"
        }

        val secili = ayetHavuzu[abs(dayOfYear + offset) % ayetHavuzu.size]
        val ayniGun = (sonSenkronGun == dayOfYear)

        val baslik = if (ayniGun) oku(prefs, "widget_ayet_baslik", varsayilanBaslik) else varsayilanBaslik
        val arapca = if (ayniGun) oku(prefs, "widget_ayet_arapca", secili.arapca) else secili.arapca
        val meal = if (ayniGun) oku(prefs, "widget_ayet_meal", secili.meal(dil)) else secili.meal(dil)
        val kaynak = if (ayniGun) oku(prefs, "widget_ayet_kaynak", secili.kaynak(dil)) else secili.kaynak(dil)

        return arrayOf(baslik, arapca, meal, kaynak)
    }

    fun gunlukHadisGetir(prefs: SharedPreferences): Array<String> {
        val dil = oku(prefs, "widget_dil", "TR")
        val offset = oku(prefs, "widget_offset", "0").toIntOrNull() ?: 0
        val dayOfYear = Calendar.getInstance().get(Calendar.DAY_OF_YEAR)
        val sonSenkronGun = oku(prefs, "widget_son_gun", "0").toIntOrNull() ?: 0

        val varsayilanBaslik = when (dil.uppercase()) {
            "EN" -> "Vakt-i Beraat • Hadith of the Day"
            "DE" -> "Vakt-i Beraat • Hadith des Tages"
            "FR" -> "Vakt-i Beraat • Hadith du Jour"
            else -> "Vakt-i Beraat • Günün Hadisi"
        }

        val secili = hadisHavuzu[abs(dayOfYear + offset) % hadisHavuzu.size]
        val ayniGun = (sonSenkronGun == dayOfYear)

        val baslik = if (ayniGun) oku(prefs, "widget_hadis_baslik", varsayilanBaslik) else varsayilanBaslik
        val arapca = if (ayniGun) oku(prefs, "widget_hadis_arapca", secili.arapca) else secili.arapca
        val meal = if (ayniGun) oku(prefs, "widget_hadis_meal", secili.meal(dil)) else secili.meal(dil)
        val kaynak = if (ayniGun) oku(prefs, "widget_hadis_kaynak", secili.kaynak(dil)) else secili.kaynak(dil)

        return arrayOf(baslik, arapca, meal, kaynak)
    }

    private fun kurWakeupAlarm(
        context: Context,
        actionName: String,
        triggerAtMs: Long,
        requestCode: Int,
        exact: Boolean
    ) {
        try {
            val alarm = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
            val intent = Intent(context, VaktiBeraatWidgetAlarmReceiver::class.java).apply {
                action = actionName
            }
            val flags = PendingIntent.FLAG_UPDATE_CURRENT or
                (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0)
            val pi = PendingIntent.getBroadcast(context, requestCode, intent, flags)

            val guvenliTetikMs = maxOf(System.currentTimeMillis() + 5000L, triggerAtMs)
            val exactIzinli = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                alarm.canScheduleExactAlarms()
            } else {
                true
            }

            if (exact && exactIzinli) {
                try {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                        alarm.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, guvenliTetikMs, pi)
                    } else {
                        alarm.setExact(AlarmManager.RTC_WAKEUP, guvenliTetikMs, pi)
                    }
                    return
                } catch (_: SecurityException) {
                }
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                alarm.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, guvenliTetikMs, pi)
            } else {
                alarm.set(AlarmManager.RTC_WAKEUP, guvenliTetikMs, pi)
            }
        } catch (_: Exception) {
        }
    }

    /**
     * AlarmManager + WorkManager Çift Güvenceli Senkronizasyon:
     * 1. Tam vakit girişinde (hedefEpochMs + 1 sn) AlarmManager + WorkManager
     * 2. Gece 00:01:00 gün/takvim/ayet/hadis yenilemesi (AlarmManager + WorkManager)
     * 3. 15 dakikalık kalıcı WorkManager + RTC_WAKEUP anti-drift yenilemesi
     */
    fun zamanlayicilariPlanla(context: Context, hedefVakitMs: Long, zorla: Boolean = false) {
        val simdi = System.currentTimeMillis()
        val onceki = sonPlanlamaMs.get()
        if (!zorla && (simdi - onceki) < MIN_PLANLAMA_ARALIGI_MS) {
            return
        }
        sonPlanlamaMs.set(simdi)

        val appCtx = context.applicationContext ?: context
        arkaPlanExecutor.execute {
            try {
                kurWakeupAlarm(
                    context = appCtx,
                    actionName = ACTION_WIDGET_PRAYER_TRANSITION,
                    triggerAtMs = hedefVakitMs + 1000L,
                    requestCode = REQ_PRAYER_TRANSITION,
                    exact = true
                )
                kurWakeupAlarm(
                    context = appCtx,
                    actionName = ACTION_WIDGET_MIDNIGHT_REFRESH,
                    triggerAtMs = geceYarisiMs(),
                    requestCode = REQ_MIDNIGHT_REFRESH,
                    exact = true
                )
                kurWakeupAlarm(
                    context = appCtx,
                    actionName = ACTION_WIDGET_HEARTBEAT,
                    triggerAtMs = System.currentTimeMillis() + 15L * 60L * 1000L,
                    requestCode = REQ_HEARTBEAT,
                    exact = false
                )
                VaktiBeraatWidgetWorker.planla(appCtx, hedefVakitMs)
            } catch (_: Throwable) {
            }
        }
    }

    // Ayet / Hadis widget provider'ları ile geriye dönük uyumluluk
    fun zamanlayiciKur(context: Context, providerClass: Class<*>, hedefMs: Long, requestCode: Int) {
        kurWakeupAlarm(
            context = context,
            actionName = ACTION_WIDGET_MIDNIGHT_REFRESH,
            triggerAtMs = hedefMs,
            requestCode = REQ_MIDNIGHT_REFRESH,
            exact = true
        )
    }

    fun tumSayacWidgetlariniSimdiYenile(context: Context) {
        try {
            val mgr = AppWidgetManager.getInstance(context)
            val prefs = HomeWidgetPlugin.getData(context)

            val namazIds = mgr.getAppWidgetIds(ComponentName(context, VaktiHuzurNamazWidgetProvider::class.java))
            if (namazIds.isNotEmpty()) {
                VaktiHuzurNamazWidgetProvider().onUpdate(context, mgr, namazIds, prefs)
            }

            val siradakiIds = mgr.getAppWidgetIds(ComponentName(context, VaktiHuzurSiradakiWidgetProvider::class.java))
            if (siradakiIds.isNotEmpty()) {
                VaktiHuzurSiradakiWidgetProvider().onUpdate(context, mgr, siradakiIds, prefs)
            }

            val karmaIds = mgr.getAppWidgetIds(ComponentName(context, VaktiHuzurKarmaWidgetProvider::class.java))
            if (karmaIds.isNotEmpty()) {
                VaktiHuzurKarmaWidgetProvider().onUpdate(context, mgr, karmaIds, prefs)
            }

            val mini21Ids = mgr.getAppWidgetIds(ComponentName(context, VaktiHuzurMini2x1WidgetProvider::class.java))
            if (mini21Ids.isNotEmpty()) {
                VaktiHuzurMini2x1WidgetProvider().onUpdate(context, mgr, mini21Ids, prefs)
            }

            val mini22Ids = mgr.getAppWidgetIds(ComponentName(context, VaktiHuzurMini2x2WidgetProvider::class.java))
            if (mini22Ids.isNotEmpty()) {
                VaktiHuzurMini2x2WidgetProvider().onUpdate(context, mgr, mini22Ids, prefs)
            }
        } catch (_: Exception) {
        }
    }

    /** MainActivity / BroadcastReceiver gibi ana iş parçacığı çağrılarını bloklamadan arka planda günceller */
    fun tumWidgetlariAsenkronGuncelle(context: Context, zorla: Boolean = false) {
        val appCtx = context.applicationContext ?: context
        arkaPlanExecutor.execute {
            tumWidgetlariGuncelle(appCtx, zorla = zorla)
        }
    }

    fun tumWidgetlariGuncelle(context: Context, zorla: Boolean = false) {
        val simdi = System.currentTimeMillis()
        val onceki = sonGuncellemeMs.get()
        if (!zorla && (simdi - onceki) < MIN_GUNCELLEME_ARALIGI_MS) {
            return
        }
        sonGuncellemeMs.set(simdi)

        try {
            val mgr = AppWidgetManager.getInstance(context)
            val prefs = HomeWidgetPlugin.getData(context)

            tumSayacWidgetlariniSimdiYenile(context)

            val ayetIds = mgr.getAppWidgetIds(ComponentName(context, VaktiHuzurAyetWidgetProvider::class.java))
            if (ayetIds.isNotEmpty()) {
                VaktiHuzurAyetWidgetProvider().onUpdate(context, mgr, ayetIds, prefs)
            }

            val hadisIds = mgr.getAppWidgetIds(ComponentName(context, VaktiHuzurHadisWidgetProvider::class.java))
            if (hadisIds.isNotEmpty()) {
                VaktiHuzurHadisWidgetProvider().onUpdate(context, mgr, hadisIds, prefs)
            }

            val birlesikIds = mgr.getAppWidgetIds(ComponentName(context, VaktiHuzurAyetHadisWidgetProvider::class.java))
            if (birlesikIds.isNotEmpty()) {
                VaktiHuzurAyetHadisWidgetProvider().onUpdate(context, mgr, birlesikIds, prefs)
            }

            val siradaki = hesaplaSiradakiVakit(prefs)
            zamanlayicilariPlanla(context, siradaki.hedefEpochMs, zorla = zorla)
        } catch (_: Throwable) {
        }
    }

    /** Ertesi gün gece 00:01:00 zaman damgasını döndürür */
    fun geceYarisiMs(): Long {
        val cal = Calendar.getInstance().apply {
            add(Calendar.DAY_OF_YEAR, 1)
            set(Calendar.HOUR_OF_DAY, 0)
            set(Calendar.MINUTE, 1)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }
        return cal.timeInMillis
    }
}
