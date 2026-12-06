package com.berat.vaktiberaat

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.graphics.Color
import android.os.Build
import android.os.Bundle
import android.os.SystemClock
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetPlugin
import es.antonborri.home_widget.HomeWidgetProvider

class VaktiHuzurNamazWidgetProvider : HomeWidgetProvider() {
    override fun onEnabled(context: Context) {
        super.onEnabled(context)
        VaktiBeraatWidgetHelper.tumWidgetlariGuncelle(context)
    }

    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle
    ) {
        super.onAppWidgetOptionsChanged(context, appWidgetManager, appWidgetId, newOptions)
        onUpdate(context, appWidgetManager, intArrayOf(appWidgetId), HomeWidgetPlugin.getData(context))
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        val act = intent.action ?: return
        if (act == VaktiBeraatWidgetHelper.ACTION_WIDGET_TICK ||
            act == VaktiBeraatWidgetHelper.ACTION_WIDGET_PRAYER_TRANSITION ||
            act == VaktiBeraatWidgetHelper.ACTION_WIDGET_MIDNIGHT_REFRESH ||
            act == VaktiBeraatWidgetHelper.ACTION_WIDGET_HEARTBEAT ||
            act == Intent.ACTION_USER_PRESENT ||
            act == Intent.ACTION_SCREEN_ON ||
            act == Intent.ACTION_TIME_CHANGED ||
            act == Intent.ACTION_TIMEZONE_CHANGED ||
            act == Intent.ACTION_DATE_CHANGED ||
            act == Intent.ACTION_BOOT_COMPLETED
        ) {
            val mgr = AppWidgetManager.getInstance(context)
            val ids = mgr.getAppWidgetIds(ComponentName(context, VaktiHuzurNamazWidgetProvider::class.java))
            if (ids.isNotEmpty()) {
                onUpdate(context, mgr, ids, HomeWidgetPlugin.getData(context))
            }
        }
    }

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        // Sistem saatine göre kayıtlı çok günlük (bugün/yarın) vakit listesinden o anki & sıradaki vakti hesapla
        val siradakiBilgi = VaktiBeraatWidgetHelper.hesaplaSiradakiVakit(widgetData)
        val canliKalanMs = (siradakiBilgi.hedefEpochMs - System.currentTimeMillis()).coerceAtLeast(1000L)

        // Vakit bitiş anı + Gece 00:01 + 15 dk AlarmManager & WorkManager senkronizasyonlarını planla
        VaktiBeraatWidgetHelper.zamanlayicilariPlanla(context, siradakiBilgi.hedefEpochMs)

        val bugunVakit = siradakiBilgi.gunlukVakitler
        val renkAktif = Color.parseColor("#D9B650")
        val renkNormal = Color.parseColor("#F2E2B6")
        val renkEtiketAktif = Color.parseColor("#D9B650")
        val renkEtiketNormal = Color.parseColor("#B7D4C5")

        for (widgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.vakti_huzur_namaz_widget)

            val konum = VaktiBeraatWidgetHelper.oku(widgetData, "widget_konum", "İstanbul")
            val hicri = VaktiBeraatWidgetHelper.oku(widgetData, "widget_hicri_tarih", "Diyanet Namaz Vakitleri")

            val etImsak = VaktiBeraatWidgetHelper.oku(widgetData, "widget_etiket_imsak", "İmsak")
            val etGunes = VaktiBeraatWidgetHelper.oku(widgetData, "widget_etiket_gunes", "Güneş")
            val etOgle = VaktiBeraatWidgetHelper.oku(widgetData, "widget_etiket_ogle", "Öğle")
            val etIkindi = VaktiBeraatWidgetHelper.oku(widgetData, "widget_etiket_ikindi", "İkindi")
            val etAksam = VaktiBeraatWidgetHelper.oku(widgetData, "widget_etiket_aksam", "Akşam")
            val etYatsi = VaktiBeraatWidgetHelper.oku(widgetData, "widget_etiket_yatsi", "Yatsı")

            views.setTextViewText(R.id.tv_widget_baslik, "Vakt-i Beraat • $konum")
            views.setTextViewText(R.id.tv_widget_hicri, hicri)
            views.setTextViewText(R.id.tv_siradaki_vakit, siradakiBilgi.baslik)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                views.setChronometerCountDown(R.id.tv_kalan_sure, true)
            }
            views.setChronometer(
                R.id.tv_kalan_sure,
                SystemClock.elapsedRealtime() + canliKalanMs,
                "%s",
                true
            )

            views.setTextViewText(R.id.tv_etiket_imsak, etImsak)
            views.setTextViewText(R.id.tv_etiket_gunes, etGunes)
            views.setTextViewText(R.id.tv_etiket_ogle, etOgle)
            views.setTextViewText(R.id.tv_etiket_ikindi, etIkindi)
            views.setTextViewText(R.id.tv_etiket_aksam, etAksam)
            views.setTextViewText(R.id.tv_etiket_yatsi, etYatsi)

            views.setTextViewText(R.id.tv_vakit_imsak, bugunVakit.imsak)
            views.setTextViewText(R.id.tv_vakit_gunes, bugunVakit.gunes)
            views.setTextViewText(R.id.tv_vakit_ogle, bugunVakit.ogle)
            views.setTextViewText(R.id.tv_vakit_ikindi, bugunVakit.ikindi)
            views.setTextViewText(R.id.tv_vakit_aksam, bugunVakit.aksam)
            views.setTextViewText(R.id.tv_vakit_yatsi, bugunVakit.yatsi)

            val aktifKey = siradakiBilgi.siradakiVakitKey
            views.setTextColor(R.id.tv_etiket_imsak, if (aktifKey == "imsak") renkEtiketAktif else renkEtiketNormal)
            views.setTextColor(R.id.tv_vakit_imsak, if (aktifKey == "imsak") renkAktif else renkNormal)
            views.setTextColor(R.id.tv_etiket_gunes, if (aktifKey == "gunes") renkEtiketAktif else renkEtiketNormal)
            views.setTextColor(R.id.tv_vakit_gunes, if (aktifKey == "gunes") renkAktif else renkNormal)
            views.setTextColor(R.id.tv_etiket_ogle, if (aktifKey == "ogle") renkEtiketAktif else renkEtiketNormal)
            views.setTextColor(R.id.tv_vakit_ogle, if (aktifKey == "ogle") renkAktif else renkNormal)
            views.setTextColor(R.id.tv_etiket_ikindi, if (aktifKey == "ikindi") renkEtiketAktif else renkEtiketNormal)
            views.setTextColor(R.id.tv_vakit_ikindi, if (aktifKey == "ikindi") renkAktif else renkNormal)
            views.setTextColor(R.id.tv_etiket_aksam, if (aktifKey == "aksam") renkEtiketAktif else renkEtiketNormal)
            views.setTextColor(R.id.tv_vakit_aksam, if (aktifKey == "aksam") renkAktif else renkNormal)
            views.setTextColor(R.id.tv_etiket_yatsi, if (aktifKey == "yatsi") renkEtiketAktif else renkEtiketNormal)
            views.setTextColor(R.id.tv_vakit_yatsi, if (aktifKey == "yatsi") renkAktif else renkNormal)

            val intent = Intent(context, MainActivity::class.java)
            val pendingIntent = PendingIntent.getActivity(
                context,
                0,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(R.id.widget_namaz_root, pendingIntent)

            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}
