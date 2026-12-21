package com.app.service;

import java.util.UUID;

import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class PortfolioGuestService {
    public record Guest(long userId, String username, String email) {}

    private final JdbcTemplate jdbc;
    public PortfolioGuestService(JdbcTemplate jdbc) { this.jdbc = jdbc; }

    @Transactional
    public Guest allocate() {
        // The shared DB row makes the ceiling apply across simultaneous processes.
        if (jdbc.update("UPDATE demo_guest_quota SET admitted=admitted+1 WHERE quota_id=1 AND admitted<300") != 1) {
            return null;
        }
        String username = "guest_" + UUID.randomUUID().toString().replace("-", "");
        String email = username + "@example.invalid";
        jdbc.update("INSERT INTO users(login_id,email,nickname,role,push_enabled,is_admin) VALUES (?,?,?,?,0,'N')",
                username, email, "체험 사용자", "USER");
        Long id = jdbc.queryForObject("SELECT user_id FROM users WHERE login_id=?", Long.class, username);
        if (id == null) throw new IllegalStateException("Guest account missing");
        return new Guest(id, username, email);
    }
}
