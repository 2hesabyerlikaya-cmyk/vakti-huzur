package com.berat.vaktiberaat

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.os.Build
import android.os.Bundle
import android.os.SystemClock
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetPlugin
import es.antonborri.home_widget.HomeWidgetProvider

/**
 * Mini 2x1 Namaz Vakti Widget'ı:
 * Ana ekranda tek satırda (2x1) az yer kaplayan sade sıradaki vakit ve canlı geri sayım.
 */
class VaktiHuzurMini2x1WidgetProvider : HomeWidgetProvider() {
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
            val ids = mgr.getAppWidgetIds(ComponentName(context, VaktiHuzurMini2x1WidgetProvider::class.java))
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
        val siradakiBilgi = VaktiBeraatWidgetHelper.hesaplaSiradakiVakit(widgetData)
        val canliKalanMs = (siradakiBilgi.hedefEpochMs - System.currentTimeMillis()).coerceAtLeast(1000L)

        VaktiBeraatWidgetHelper.zamanlayicilariPlanla(context, siradakiBilgi.hedefEpochMs)

        for (widgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.vakti_huzur_mini_2x1_widget)

            views.setTextViewText(R.id.tv_mini21_vakit, siradakiBilgi.siradakiVakitAd)
            views.setTextViewText(R.id.tv_mini21_saat, siradakiBilgi.siradakiVakitSaat)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                views.setChronometerCountDown(R.id.tv_mini21_kalan, true)
            }
            views.setChronometer(
                R.id.tv_mini21_kalan,
                SystemClock.elapsedRealtime() + canliKalanMs,
                "%s",
                true
            )

            val intent = Intent(context, MainActivity::class.java)
            val pendingIntent = PendingIntent.getActivity(
                context,
                7,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(R.id.widget_mini21_root, pendingIntent)

            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}
