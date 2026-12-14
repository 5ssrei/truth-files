package com.truthfiles.repository;

import com.truthfiles.entity.ActionType;
import com.truthfiles.entity.InvestigationLog;
import java.util.List;
import org.springframework.data.jpa.repository.JpaRepository;

public interface InvestigationLogRepository extends JpaRepository<InvestigationLog, Long> {
    List<InvestigationLog> findByProgressIdOrderByIdAsc(Long progressId);

    List<InvestigationLog> findByProgressIdAndActionType(Long progressId, ActionType actionType);
}
