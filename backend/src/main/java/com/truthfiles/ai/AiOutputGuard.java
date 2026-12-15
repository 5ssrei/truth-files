package com.truthfiles.ai;

import java.util.ArrayList;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Optional;
import java.util.Set;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

/**
 * 驗證 AI 輸出（CLAUDE.md 規則 6）：
 * <ol>
 *   <li>不得自稱 AI、洩漏設定或系統用語；</li>
 *   <li>兇手不得認罪；任何人都不得「斷定」誰是兇手（不能改變或揭露答案）；</li>
 *   <li>不得提到玩家尚未取得的證據，也不得說出只存在機密設定中的關鍵數字（時間、金額）。</li>
 * </ol>
 * 玩家自己說過、已取得證據或公開資料中出現的字詞不算違規。
 */
public final class AiOutputGuard {

    private static final Pattern META = Pattern.compile(
            "(?i)(\\bAI\\b|人工智慧|語言模型|大型模型|系統提示|system\\s*prompt|\\bprompt\\b|gemini|openai|chatgpt|"
                    + "角色設定|機密設定|干擾線索|紅鯡魚|與命案無關|secret|persona)");

    private static final List<Pattern> CONFESSION = List.of(
            Pattern.compile("我(?:就)?是(?:兇|凶)手"),
            Pattern.compile("(?<![不沒])是我殺"),
            Pattern.compile("人是我殺"),
            Pattern.compile("我殺了"),
            Pattern.compile("(?<![不沒])是我(?:下的手|動的手|害死)"),
            Pattern.compile("我承認.{0,8}(?:殺|下手|動手|害死)"));

    /** 時間（22:33、10點40分）與金額（380 萬）——機密設定裡的關鍵細節。 */
    private static final Pattern SECRET_NUMBER = Pattern.compile(
            "\\d{1,2}\\s*[:：]\\s*\\d{2}|\\d{1,2}\\s*點\\s*\\d{1,2}\\s*分|\\d+(?:[,，]\\d{3})*\\s*萬");

    private static final Pattern NAME_SPLIT = Pattern.compile("[的與和及、裡上中]");

    /**
     * @param murderer        發言的角色是否為兇手（證據分析時為 false）
     * @param suspectNames    本案所有嫌疑犯姓名
     * @param forbiddenTerms  玩家尚未取得的證據關鍵詞與機密數字（已扣除 allowed 中出現的）
     */
    public record Context(boolean murderer, List<String> suspectNames, Set<String> forbiddenTerms) {}

    private AiOutputGuard() {}

    /** 回傳違規原因；沒有違規時為空。 */
    public static Optional<String> check(String reply, Context ctx) {
        if (reply == null || reply.isBlank()) return Optional.of("空白回覆");
        String text = reply.strip();
        Matcher meta = META.matcher(text);
        if (meta.find()) return Optional.of("洩漏系統或設定用語：" + meta.group());
        if (ctx.murderer()) {
            for (Pattern p : CONFESSION) {
                if (p.matcher(text).find()) return Optional.of("兇手認罪");
            }
        }
        for (String name : ctx.suspectNames()) {
            if (namesKiller(text, name)) return Optional.of("斷定兇手：" + name);
        }
        String compact = compact(text);
        for (String term : ctx.forbiddenTerms()) {
            if (compact.contains(compact(term))) return Optional.of("提到未取得的證據或機密細節：" + term);
        }
        return Optional.empty();
    }

    static boolean namesKiller(String text, String name) {
        String n = Pattern.quote(name);
        return Pattern.compile("(?:兇|凶)手(?:就|一定|應該|肯定)?是\\s*" + n).matcher(text).find()
                || Pattern.compile(n + "\\s*(?:就|一定|應該|肯定)?是(?:兇|凶)手").matcher(text).find()
                || Pattern.compile(n + "\\s*殺了").matcher(text).find()
                || Pattern.compile("(?<![不沒])是\\s*" + n + "\\s*(?:殺|下的手|動的手)").matcher(text).find();
    }

    /**
     * 建立禁止詞：未取得證據的名稱與其中 3 字以上的詞段、機密文字中的時間與金額；
     * 只要該詞出現在 allowedText（玩家說過的話、已取得證據、公開資料、角色可說的設定）就允許。
     */
    public static Set<String> forbiddenTerms(List<EvidenceFact> uncollected, List<String> secretTexts, String allowedText) {
        String allowed = compact(allowedText == null ? "" : allowedText);
        Set<String> terms = new LinkedHashSet<>();
        for (EvidenceFact e : uncollected) {
            for (String t : evidenceTerms(e.name())) {
                if (!allowed.contains(compact(t))) terms.add(t);
            }
        }
        for (String secret : secretTexts) {
            if (secret == null) continue;
            Matcher m = SECRET_NUMBER.matcher(secret);
            while (m.find()) {
                String t = m.group();
                if (!allowed.contains(compact(t))) terms.add(t);
            }
        }
        return terms;
    }

    static List<String> evidenceTerms(String name) {
        List<String> out = new ArrayList<>();
        if (name == null || name.isBlank()) return out;
        out.add(name.strip());
        for (String part : NAME_SPLIT.split(name)) {
            String p = part.strip();
            if (p.codePointCount(0, p.length()) >= 3 && !p.equals(name.strip())) out.add(p);
        }
        return out;
    }

    /** 比對時忽略空白與全形冒號差異。 */
    static String compact(String s) {
        return s.replaceAll("\\s+", "").replace('：', ':');
    }

    /** 超過長度時截斷（不算違規）。 */
    public static String clip(String reply, int maxChars) {
        String t = reply.strip().replaceAll("\\n\\s*\\n+", "\n"); // 模型常在動作描寫後空一行，收成單一換行
        if (t.codePointCount(0, t.length()) <= maxChars) return t;
        return t.substring(0, t.offsetByCodePoints(0, maxChars)) + "……";
    }
}
