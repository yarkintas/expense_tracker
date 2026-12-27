package com.yarkintas.harcama_takibi

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews

class ExpenseWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        for (appWidgetId in appWidgetIds) {
            updateWidget(context, appWidgetManager, appWidgetId)
        }
    }

    companion object {
        private const val REQUEST_CODE_OPEN_APP = 4001
        private const val REQUEST_CODE_QUICK_ADD = 4002

        fun updateAllWidgets(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val componentName = ComponentName(context, ExpenseWidgetProvider::class.java)
            val ids = manager.getAppWidgetIds(componentName)
            for (id in ids) {
                updateWidget(context, manager, id)
            }
        }

        private fun updateWidget(
            context: Context,
            appWidgetManager: AppWidgetManager,
            appWidgetId: Int,
        ) {
            val prefs = context.getSharedPreferences(
                MainActivity.WIDGET_PREFS_NAME,
                Context.MODE_PRIVATE,
            )
            val periodLabel = prefs.getString(MainActivity.KEY_PERIOD_LABEL, "Bu Ay") ?: "Bu Ay"
            val balanceText = prefs.getString(MainActivity.KEY_BALANCE_TEXT, "₺0,00") ?: "₺0,00"
            val incomeText = prefs.getString(MainActivity.KEY_INCOME_TEXT, "₺0,00") ?: "₺0,00"
            val expenseText = prefs.getString(MainActivity.KEY_EXPENSE_TEXT, "₺0,00") ?: "₺0,00"

            val views = RemoteViews(context.packageName, R.layout.expense_widget_layout)
            views.setTextViewText(R.id.widget_period, periodLabel)
            views.setTextViewText(R.id.widget_balance, balanceText)
            views.setTextViewText(R.id.widget_income, incomeText)
            views.setTextViewText(R.id.widget_expense, expenseText)

            val openIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP
            }
            val openPendingIntent = PendingIntent.getActivity(
                context,
                REQUEST_CODE_OPEN_APP,
                openIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            views.setOnClickPendingIntent(R.id.widget_root, openPendingIntent)

            val addIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP
                putExtra(MainActivity.EXTRA_QUICK_ACTION, "quick_add_expense")
            }
            val addPendingIntent = PendingIntent.getActivity(
                context,
                REQUEST_CODE_QUICK_ADD,
                addIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            views.setOnClickPendingIntent(R.id.widget_add_button, addPendingIntent)

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
