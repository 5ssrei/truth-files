package com.truthfiles.repository;

import com.truthfiles.dto.GameRecordDto;
import com.truthfiles.entity.UserCaseProgress;
import jakarta.persistence.LockModeType;
import java.util.List;
import java.util.Optional;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface UserCaseProgressRepository extends JpaRepository<UserCaseProgress, Long> {

    Optional<UserCaseProgress> findByUserIdAndCaseId(Long userId, Long caseId);

    /** SELECT ... FOR UPDATE，避免同一玩家同時送出多次指認／調查。 */
    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select p from UserCaseProgress p where p.id = :id")
    Optional<UserCaseProgress> findByIdForUpdate(@Param("id") Long id);

    /** 個人遊戲紀錄（對應 queries.sql #9）。 */
    @Query("""
            select new com.truthfiles.dto.GameRecordDto(p.id, c.id, c.title, p.status, p.score, p.attempts,
                   p.hintsUsed, p.startedAt, p.completedAt)
            from UserCaseProgress p join GameCase c on c.id = p.caseId
            where p.userId = :userId
            order by p.startedAt desc, p.id desc
            """)
    List<GameRecordDto> findRecordsByUserId(@Param("userId") Long userId);
}
