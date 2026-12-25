package com.yahia.mushaf_mufassar

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.graphics.BitmapFactory
import android.net.Uri
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import java.io.File

/** Shared drawing code: shows a PNG rendered by the Flutter side, or a hint until one exists. */
object WidgetImage {
    fun update(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        imagePath: String?,
        launchUri: String?,
    ) {
        for (id in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.widget_image)
            var shown = false
            if (imagePath != null && File(imagePath).exists()) {
                val bmp = BitmapFactory.decodeFile(imagePath)
                if (bmp != null) {
                    views.setImageViewBitmap(R.id.widget_img, bmp)
                    shown = true
                }
            }
            views.setViewVisibility(R.id.widget_img, if (shown) View.VISIBLE else View.GONE)
            views.setViewVisibility(R.id.widget_empty, if (shown) View.GONE else View.VISIBLE)
            val uri = if (launchUri != null) Uri.parse(launchUri) else null
            val pending = HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java, uri)
            views.setOnClickPendingIntent(R.id.widget_root, pending)
            appWidgetManager.updateAppWidget(id, views)
        }
    }

    fun existing(prefs: SharedPreferences, key: String): String? {
        val p = prefs.getString(key, null) ?: return null
        return if (File(p).exists()) p else null
    }
}
