package com.berat.vaktiberaat

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * Namaz vakti geçişi, gece yarısı (00:00), periyodik anti-drift yenileme,
 * cihaz yeniden başlatma ve sistem saati / saat dilimi değişikliklerinde
 * tüm ana ekran widget'larını sistem saatine göre anında yeniden senkronize eder.
 */
class VaktiBeraatWidgetAlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        val action = intent?.action ?: return
        when (action) {
            VaktiBeraatWidgetHelper.ACTION_WIDGET_PRAYER_TRANSITION,
            VaktiBeraatWidgetHelper.ACTION_WIDGET_MIDNIGHT_REFRESH,
            VaktiBeraatWidgetHelper.ACTION_WIDGET_HEARTBEAT,
            VaktiBeraatWidgetHelper.ACTION_WIDGET_TICK,
            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_LOCKED_BOOT_COMPLETED,
            Intent.ACTION_MY_PACKAGE_REPLACED,
            Intent.ACTION_TIME_CHANGED,
            Intent.ACTION_TIMEZONE_CHANGED,
            Intent.ACTION_DATE_CHANGED -> {
                VaktiBeraatWidgetHelper.tumWidgetlariAsenkronGuncelle(context, zorla = true)
            }
        }
    }
}
