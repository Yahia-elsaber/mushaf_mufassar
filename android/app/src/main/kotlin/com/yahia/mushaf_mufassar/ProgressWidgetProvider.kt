package com.yahia.mushaf_mufassar

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import es.antonborri.home_widget.HomeWidgetProvider

/** "نجمة الختمة": khatma progress and a shortcut back to the last ayah read. */
class ProgressWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val path = WidgetImage.existing(widgetData, "progress_img")
        val uri = widgetData.getString("progressuri", null)
        WidgetImage.update(context, appWidgetManager, appWidgetIds, path, uri)
    }
}
