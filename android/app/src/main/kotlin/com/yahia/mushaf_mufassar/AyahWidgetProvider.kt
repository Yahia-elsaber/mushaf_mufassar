package com.yahia.mushaf_mufassar

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import es.antonborri.home_widget.HomeWidgetProvider
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/** "آية اليوم": picks today's pre-rendered image (the app renders 7 days ahead). */
class AyahWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val today = SimpleDateFormat("yyyyMMdd", Locale.US).format(Date())
        var path = WidgetImage.existing(widgetData, "ayah_$today")
        var uri = widgetData.getString("ayahuri_$today", null)
        if (path == null) {
            path = WidgetImage.existing(widgetData, "ayah_latest")
            uri = widgetData.getString("ayahuri_latest", null)
        }
        WidgetImage.update(context, appWidgetManager, appWidgetIds, path, uri)
    }
}
