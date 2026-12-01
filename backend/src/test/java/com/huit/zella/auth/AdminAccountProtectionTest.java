package com.huit.zella.auth;

import lombok.AccessLevel;
import lombok.experimental.FieldDefaults;
import com.huit.zella.common.exception.BusinessException;
import com.huit.zella.customer.CustomerRepository;
import com.huit.zella.enums.RoleEnum;
import com.huit.zella.staff.StaffRepository;
import com.huit.zella.user.UserAccountRequest;
import org.junit.jupiter.api.Test;
import org.springframework.security.crypto.password.PasswordEncoder;

import java.util.List;
import java.util.Optional;
import java.util.Set;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;

@FieldDefaults(level = AccessLevel.PRIVATE, makeFinal = true)
class AdminAccountProtectionTest {
    UserRepository users = mock(UserRepository.class);
    UserService service = new UserService(users, mock(RoleRepository.class),
            mock(PasswordEncoder.class), mock(CustomerRepository.class),
            mock(RefreshSessionRepository.class), mock(StaffRepository.class));

    @Test
    void lastActiveAdminCannotBeDisabledOrDemoted() {
        var admin = account(2L, RoleEnum.ADMIN);
        when(users.findById(2L)).thenReturn(Optional.of(admin));
        when(users.lockById(2L)).thenReturn(Optional.of(admin));
        when(users.lockAccounts()).thenReturn(List.of(admin));

        assertError("LAST_ADMIN", () -> service.update(2L, update(false, RoleEnum.ADMIN)));
        assertError("LAST_ADMIN", () -> service.update(2L, update(true, RoleEnum.SALES)));
        assertError("ADMIN_DELETE_BLOCKED", () -> service.deleteUser(2L));
    }

    private User account(long id, RoleEnum role) {
        var user = new User();
        user.setId(id);
        user.setActive(true);
        user.setRoles(Set.of(new Role(id, role.name(), role.name(), null)));
        return user;
    }

    private UserAccountRequest update(boolean active, RoleEnum role) {
        return new UserAccountRequest("tester", "new-password", "tester@example.test", Set.of(role.name()), active);
    }

    private void assertError(String code, Runnable action) {
        assertEquals(code, assertThrows(BusinessException.class, action::run).getCode());
    }
}
