package com.truthfiles.service;

import static org.assertj.core.api.Assertions.assertThat;

import com.truthfiles.config.GameProperties;
import org.junit.jupiter.api.Test;

class ScoringServiceTest {

    private final ScoringService scoring = new ScoringService(new GameProperties(500, 50, 100, 3));

    @Test
    void baseScorePlusKeyEvidenceMinusPenalties() {
        assertThat(scoring.score(1000, 350, 1, 1)).isEqualTo(500 + 350 - 50 - 100);
    }

    @Test
    void neverBelowZero() {
        assertThat(scoring.score(1000, 0, 20, 2)).isZero();
    }

    @Test
    void cappedAtCaseMaxScore() {
        assertThat(scoring.score(800, 900, 0, 0)).isEqualTo(800);
    }

    @Test
    void attemptsLeftNeverNegative() {
        assertThat(scoring.attemptsLeft(0)).isEqualTo(3);
        assertThat(scoring.attemptsLeft(3)).isZero();
        assertThat(scoring.attemptsLeft(5)).isZero();
    }
}
