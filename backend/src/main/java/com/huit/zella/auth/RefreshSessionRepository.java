package com.huit.zella.auth;

import jakarta.persistence.LockModeType;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import java.util.Optional;
import java.util.List;

public interface RefreshSessionRepository extends JpaRepository<RefreshSession, Long> {
    List<RefreshSession> findByUserIdAndRevokedAtIsNull(Long userId);

    default void revokeAllForUser(Long userId, java.time.Instant now) {
        findByUserIdAndRevokedAtIsNull(userId).forEach(session -> session.setRevokedAt(now));
    }

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select s from RefreshSession s where s.tokenHash = :hash or s.previousTokenHash = :hash")
    Optional<RefreshSession> findForUpdate(@Param("hash") String hash);
}
