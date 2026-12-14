package com.truthfiles.service;

import com.truthfiles.dto.MeDto;
import com.truthfiles.entity.User;
import com.truthfiles.exception.ApiException;
import com.truthfiles.repository.UserCaseProgressRepository;
import com.truthfiles.repository.UserRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@Transactional(readOnly = true)
public class UserService {

    private final UserRepository users;
    private final UserCaseProgressRepository progress;

    public UserService(UserRepository users, UserCaseProgressRepository progress) {
        this.users = users;
        this.progress = progress;
    }

    public MeDto me(Long userId) {
        User u = users.findById(userId).orElseThrow(() -> ApiException.unauthorized("帳號不存在"));
        return new MeDto(u.getId(), u.getUsername(), u.getEmail(), u.getDisplayName(), u.getRole().name(),
                u.getCreatedAt(), progress.findRecordsByUserId(userId));
    }
}
