package com.truthfiles.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.IdClass;
import jakarta.persistence.Table;
import java.io.Serializable;
import java.time.LocalDateTime;
import java.util.Objects;

/** 玩家在某個查證任務的進度。 */
@Entity
@Table(name = "user_data_checks")
@IdClass(UserDataCheck.Key.class)
public class UserDataCheck {

    public static class Key implements Serializable {
        private Long progressId;
        private Long caseDataCheckId;

        public Key() {}

        public Key(Long progressId, Long caseDataCheckId) {
            this.progressId = progressId;
            this.caseDataCheckId = caseDataCheckId;
        }

        @Override
        public boolean equals(Object o) {
            return o instanceof Key k && Objects.equals(progressId, k.progressId)
                    && Objects.equals(caseDataCheckId, k.caseDataCheckId);
        }

        @Override
        public int hashCode() { return Objects.hash(progressId, caseDataCheckId); }
    }

    @Id
    @Column(name = "progress_id")
    private Long progressId;
    @Id
    @Column(name = "case_data_check_id")
    private Long caseDataCheckId;
    @Column(nullable = false)
    private Integer attempts = 0;
    @Column(name = "solved_answer")
    private String solvedAnswer;
    @Column(name = "solved_at")
    private LocalDateTime solvedAt;

    protected UserDataCheck() {}

    public UserDataCheck(Long progressId, Long caseDataCheckId) {
        this.progressId = progressId;
        this.caseDataCheckId = caseDataCheckId;
    }

    public void recordAttempt() { attempts++; }

    public void markSolved(String answer) {
        solvedAnswer = answer;
        solvedAt = LocalDateTime.now();
    }

    public boolean isSolved() { return solvedAt != null; }
    public Long getProgressId() { return progressId; }
    public Long getCaseDataCheckId() { return caseDataCheckId; }
    public Integer getAttempts() { return attempts; }
    public String getSolvedAnswer() { return solvedAnswer; }
    public LocalDateTime getSolvedAt() { return solvedAt; }
}
