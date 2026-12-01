package com.huit.zella.auth;

import jakarta.persistence.LockModeType;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.Optional;

public interface RoleRepository  extends JpaRepository<Role, Long> {
    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select r from Role r where r.id = :id")
    Optional<Role> lockByIdForPermissions(@Param("id") Long id);

    Optional<Role> findByRoleName(String roleName);

    Optional<Role> findByRoleCode(String roleCode);

    Optional<Role> findByRoleCodeIgnoreCase(String roleCode);
}
