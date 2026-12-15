package com.truthfiles.repository;

import com.truthfiles.entity.UserDataCheck;
import java.util.List;
import org.springframework.data.jpa.repository.JpaRepository;

public interface UserDataCheckRepository extends JpaRepository<UserDataCheck, UserDataCheck.Key> {

    List<UserDataCheck> findByProgressId(Long progressId);

    long countByProgressIdAndSolvedAtIsNotNull(Long progressId);
}
