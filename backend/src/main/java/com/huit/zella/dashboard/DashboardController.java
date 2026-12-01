package com.huit.zella.dashboard;

import com.huit.zella.common.api.ApiResponse;
import jakarta.validation.Valid;
import lombok.AccessLevel;
import lombok.experimental.FieldDefaults;
import lombok.RequiredArgsConstructor;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;
import java.util.Map;

@FieldDefaults(level = AccessLevel.PRIVATE, makeFinal = true)
@RestController @RequestMapping("/api/v1/dashboard") @RequiredArgsConstructor

public class DashboardController {
    DashboardService service;
    @PreAuthorize("hasAuthority('DASHBOARD_VIEW')")
    @GetMapping
    public ApiResponse<Map<String, Object>> get(@Valid @ModelAttribute DashboardQuery query) {
        return ApiResponse.success(service.report(query));
    }
}
