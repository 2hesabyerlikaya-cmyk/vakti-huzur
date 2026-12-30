package com.berat.vaktiberaat

import android.content.Context
import androidx.work.ExistingPeriodicWorkPolicy
import androidx.work.ExistingWorkPolicy
import androidx.work.OneTimeWorkRequestBuilder
import androidx.work.PeriodicWorkRequestBuilder
import androidx.work.WorkManager
import androidx.work.Worker
import androidx.work.WorkerParameters
import java.util.concurrent.TimeUnit

/**
 * Arka planda internet ve Flutter motoru tamamen kapalıyken bile
 * kayıtlı çok günlük namaz vakti listesinden sistem saatine göre
 * o anki ve sıradaki vakti hesaplayıp tüm widget'ları zorla yenileyen WorkManager işçisi.
 */
class VaktiBeraatWidgetWorker(
    appContext: Context,
    workerParams: WorkerParameters
) : Worker(appContext, workerParams) {

    override fun doWork(): Result {
        return try {
            VaktiBeraatWidgetHelper.tumWidgetlariGuncelle(applicationContext, zorla = true)
            Result.success()
        } catch (_: Throwable) {
            Result.retry()
        }
    }

    companion object {
        private const val UNIQUE_PERIODIC_WORK = "vakti_beraat_widget_periodic_sync"
        private const val UNIQUE_TRANSITION_WORK = "vakti_beraat_widget_prayer_transition"
        private const val UNIQUE_MIDNIGHT_WORK = "vakti_beraat_widget_midnight_0001"

        fun planla(context: Context, hedefVakitMs: Long) {
            try {
                val wm = WorkManager.getInstance(context.applicationContext)

                // 1. Her 15 dakikada bir kalıcı yedek senkronizasyon (Doze / OEM pil tasarrufu / yeniden başlatma korumalı)
                val periodicReq = PeriodicWorkRequestBuilder<VaktiBeraatWidgetWorker>(
                    15L,
                    TimeUnit.MINUTES
                ).build()
                wm.enqueueUniquePeriodicWork(
                    UNIQUE_PERIODIC_WORK,
                    ExistingPeriodicWorkPolicy.KEEP,
                    periodicReq
                )

                // 2. Tam sıradaki vakit girişinde (+2 sn) tek seferlik WorkManager yenilemesi (en az 60 sn güvenli taban)
                val simdiMs = System.currentTimeMillis()
                val vakitGecikmeMs = (hedefVakitMs + 2000L - simdiMs).coerceAtLeast(60_000L)
                val transitionReq = OneTimeWorkRequestBuilder<VaktiBeraatWidgetWorker>()
                    .setInitialDelay(vakitGecikmeMs, TimeUnit.MILLISECONDS)
                    .build()
                wm.enqueueUniqueWork(
                    UNIQUE_TRANSITION_WORK,
                    ExistingWorkPolicy.REPLACE,
                    transitionReq
                )

                // 3. Gece 00:01:00 gün değişiminde tek seferlik WorkManager yenilemesi
                val geceYarisiGecikmeMs =
                    (VaktiBeraatWidgetHelper.geceYarisiMs() - simdiMs).coerceAtLeast(60_000L)
                val midnightReq = OneTimeWorkRequestBuilder<VaktiBeraatWidgetWorker>()
                    .setInitialDelay(geceYarisiGecikmeMs, TimeUnit.MILLISECONDS)
                    .build()
                wm.enqueueUniqueWork(
                    UNIQUE_MIDNIGHT_WORK,
                    ExistingWorkPolicy.REPLACE,
                    midnightReq
                )
            } catch (_: Throwable) {
            }
        }
    }
}
