package com.isaac.salamanca_bus

import android.app.Activity
import android.appwidget.AppWidgetManager
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import android.view.View
import android.widget.Button
import android.widget.CheckBox
import android.widget.LinearLayout
import android.widget.TextView

/**
 * Picks the favorite stops a [FavoritesWidget] shows: when it's added to the
 * home screen, and on Android 12+ from the widget's settings later. "All
 * favorites" keeps showing every favorite, also ones added later. It also
 * offers "Alarms & reminders", for the widget to refresh every 30 seconds
 * rather than every minute.
 */
class FavoritesWidgetConfigure : Activity() {

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Backed out of: the widget isn't added (or stays as it was).
        setResult(RESULT_CANCELED)
        val id = intent?.extras?.getInt(AppWidgetManager.EXTRA_APPWIDGET_ID, AppWidgetManager.INVALID_APPWIDGET_ID)
            ?: AppWidgetManager.INVALID_APPWIDGET_ID
        if (id == AppWidgetManager.INVALID_APPWIDGET_ID) return finish()
        setContentView(R.layout.widget_configure)
        // A stray touch beside it would cancel adding the widget.
        setFinishOnTouchOutside(false)

        val data = FavoritesWidget.Companion.Data.load(this)
        findViewById<TextView>(R.id.configure_title).text = data.text("pickTitle", getString(R.string.widget_pick_title))
        val list = findViewById<LinearLayout>(R.id.configure_list)
        val picked = FavoritesWidget.picked(this, id).toSet()

        val all = CheckBox(this).apply { text = data.text("allFavorites", getString(R.string.widget_all_favorites)) }
        list.addView(all)
        val stops = data.stops.map { (ref, name) ->
            CheckBox(this).apply {
                text = if (name.isEmpty()) data.text("stop", "Stop §1", ref) else "$name · $ref"
                tag = ref
                isChecked = ref in picked
            }
        }
        stops.forEach(list::addView)
        // Picked ones that are no longer favorites: all of them, as the widget shows.
        all.isChecked = stops.none { it.isChecked }

        // "All" or some stops, never nothing.
        all.setOnCheckedChangeListener { _, checked ->
            if (checked) stops.forEach { it.isChecked = false } else if (stops.none { it.isChecked }) all.isChecked = true
        }
        for (box in stops) {
            box.setOnCheckedChangeListener { _, checked ->
                if (checked) all.isChecked = false else if (stops.none { it.isChecked }) all.isChecked = true
            }
        }

        val message = findViewById<TextView>(R.id.configure_message)
        when {
            !data.known -> message.text = getString(R.string.widget_open_app)
            data.stops.isEmpty() -> message.text = data.text("noFavorites", "Tap the star on any stop to see its next buses here.")
            else -> message.visibility = View.GONE
        }

        findViewById<TextView>(R.id.configure_often_text).text = data.text("oftenNote", getString(R.string.widget_often_note))
        findViewById<Button>(R.id.configure_often_allow).apply {
            text = data.text("allow", getString(R.string.widget_allow))
            setOnClickListener {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                    startActivity(Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM, Uri.parse("package:$packageName")))
                }
            }
        }

        findViewById<Button>(R.id.configure_cancel).apply {
            text = data.text("cancel", getString(R.string.widget_cancel))
            setOnClickListener { finish() }
        }
        findViewById<Button>(R.id.configure_ok).apply {
            text = data.text("ok", getString(R.string.widget_ok))
            setOnClickListener {
                val chosen = if (all.isChecked) emptyList() else stops.filter { it.isChecked }.map { it.tag as String }
                FavoritesWidget.pick(this@FavoritesWidgetConfigure, id, chosen)
                setResult(RESULT_OK, Intent().putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, id))
                // Android has no dialog for exact alarms, only their settings
                // screen: shown once, the first time, to ask for 30 seconds.
                val prefs = getSharedPreferences("favorites_widget", MODE_PRIVATE)
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S &&
                    !FavoritesWidget.canRefreshOften(this@FavoritesWidgetConfigure) &&
                    !prefs.getBoolean("askedOften", false)
                ) {
                    prefs.edit().putBoolean("askedOften", true).apply()
                    startActivity(Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM, Uri.parse("package:$packageName")))
                }
                finish()
            }
        }
    }

    override fun onResume() {
        super.onResume()
        // Back from "Alarms & reminders": gone once allowed.
        findViewById<View>(R.id.configure_often)?.visibility =
            if (FavoritesWidget.canRefreshOften(this)) View.GONE else View.VISIBLE
    }
}
