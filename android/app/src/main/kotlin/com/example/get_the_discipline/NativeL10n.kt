package com.example.get_the_discipline

import android.content.Context
import java.util.Locale

object NativeL10n {
    private const val PREFS_NAME = "gtd_native_prefs"
    private const val KEY_LANGUAGE_CODE = "app_language_code"

    fun setLanguageCode(context: Context, code: String) {
        val normalized = code.trim().lowercase(Locale.US)
        val valid = if (normalized == "tr" || normalized == "en") normalized else "system"
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .edit()
            .putString(KEY_LANGUAGE_CODE, valid)
            .apply()
    }

    fun getLanguageCode(context: Context): String {
        val saved = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .getString(KEY_LANGUAGE_CODE, "system")
            ?.trim()
            ?.lowercase(Locale.US)
        return if (saved == "tr" || saved == "en") saved else "system"
    }

    fun isEnglish(context: Context): Boolean {
        return when (getLanguageCode(context)) {
            "en" -> true
            "tr" -> false
            else -> Locale.getDefault().language.lowercase(Locale.US) != "tr"
        }
    }

    fun t(context: Context, tr: String, en: String): String =
        if (isEnglish(context)) en else tr
}
