package com.huit.zella.permission;

import com.huit.zella.common.exception.BusinessException;
import jakarta.persistence.EntityManager;
import lombok.AccessLevel;
import lombok.experimental.FieldDefaults;
import org.junit.jupiter.api.Test;
import org.springframework.data.domain.Sort;

import java.util.List;
import java.util.Optional;
import java.util.Set;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.verifyNoMoreInteractions;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@FieldDefaults(level = AccessLevel.PRIVATE, makeFinal = true)
class PermissionServiceTest {
    PermissionRepository repository = mock(PermissionRepository.class);
    PermissionService service = new PermissionService(repository, mock(EntityManager.class));

    @Test
    void catalogUsesStoredGroupsAndOnlyOffersDelegablePermissions() {
        var variant = new Permission("PRODUCT_VARIANT_VIEW", null, "PRODUCT_VARIANT");
        var account = new Permission("USER_EDIT", null, "USER");
        when(repository.findAll(Sort.by("groupName", "code"))).thenReturn(List.of(variant, account));
        when(repository.findAll()).thenReturn(List.of(variant, account));

        var grouped = service.getGrouped();
        assertEquals(List.of("PRODUCT_VARIANT", "USER"), grouped.stream().map(PermissionGroupResponse::groupName).toList());
        assertEquals(Set.of("PRODUCT_VARIANT_VIEW"), service.grantableCodes());
    }

    @Test
    void systemEndpointPermissionCannotBeDeleted() {
        var permission = mock(Permission.class);
        when(permission.isSystemManaged()).thenReturn(true);
        when(repository.findById("ORDER_DETAIL")).thenReturn(Optional.of(permission));

        var error = assertThrows(BusinessException.class, () -> service.delete("ORDER_DETAIL"));

        assertEquals("PROTECTED_PERMISSION", error.getCode());
        verify(repository).findById("ORDER_DETAIL");
        verifyNoMoreInteractions(repository);
    }
}

