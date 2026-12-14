package com.truthfiles.service;

import com.truthfiles.config.GameProperties;
import org.springframework.stereotype.Service;

/**
 * 分數 = 基本分 + 已取得關鍵證據分數 − 提示扣分 × 提示數 − 錯誤指認扣分 × 先前錯誤次數，
 * 結果限制在 0 ~ 案件 max_score。
 */
@Service
public class ScoringService {

    private final GameProperties props;

    public ScoringService(GameProperties props) {
        this.props = props;
    }

    public int score(int maxScore, long keyEvidencePoints, int hintsUsed, int wrongAttemptsBefore) {
        long raw = props.baseScore() + keyEvidencePoints
                - (long) props.hintPenalty() * hintsUsed
                - (long) props.wrongAccusationPenalty() * wrongAttemptsBefore;
        return (int) Math.max(0, Math.min(maxScore, raw));
    }

    public int attemptsLeft(int attempts) {
        return Math.max(0, props.maxAttempts() - attempts);
    }

    public int maxAttempts() { return props.maxAttempts(); }

    public int hintPenalty() { return props.hintPenalty(); }
}
