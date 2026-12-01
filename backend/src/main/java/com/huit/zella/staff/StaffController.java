package com.huit.zella.staff;

import com.huit.zella.common.api.ApiResponse;
import jakarta.validation.Valid;
import lombok.AccessLevel;
import lombok.experimental.FieldDefaults;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.data.domain.*;

@FieldDefaults(level = AccessLevel.PRIVATE, makeFinal = true)
@RestController
@RequestMapping("/api/v1/staff")
@RequiredArgsConstructor

public class StaffController {
    StaffService service;

    @PreAuthorize("hasAuthority('STAFF_VIEW')")
    @GetMapping
    public ApiResponse<Page<StaffResponse>> list(@RequestParam(required = false) String q, @RequestParam(required = false) Boolean active, Pageable pageable) {
        return ApiResponse.success(service.list(q, active, pageable));
    }

    @PreAuthorize("hasAuthority('STAFF_CREATE')")
    @PostMapping
    public ApiResponse<StaffResponse> create(@Valid @RequestBody StaffOnboardingRequest req) {
        return ApiResponse.success(service.create(req));
    }

    @PreAuthorize("hasAuthority('STAFF_EDIT')")
    @PutMapping("/{id}")
    public ApiResponse<StaffResponse> update(@PathVariable Long id, @Valid @RequestBody StaffRequest req) {
        return ApiResponse.success(service.update(id, req));
    }

}
