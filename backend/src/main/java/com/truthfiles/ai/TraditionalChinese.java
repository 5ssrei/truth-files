package com.truthfiles.ai;

import com.ibm.icu.text.Transliterator;

/** 把 AI 回覆中的簡體字轉為繁體（ICU 的 Hans-Hant 轉換，逐字對應）。 */
public final class TraditionalChinese {

    private static final Transliterator HANS_TO_HANT = Transliterator.getInstance("Hans-Hant");

    private TraditionalChinese() {}

    public static String convert(String text) {
        if (text == null || text.isEmpty()) return text;
        synchronized (HANS_TO_HANT) { // Transliterator 不保證執行緒安全
            return HANS_TO_HANT.transliterate(text);
        }
    }
}
