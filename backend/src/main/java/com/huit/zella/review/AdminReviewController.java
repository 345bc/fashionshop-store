package com.huit.zella.review;

import com.huit.zella.common.api.*;
import jakarta.validation.Valid;
import jakarta.validation.constraints.*;
import lombok.AccessLevel;
import lombok.experimental.FieldDefaults;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.*;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.*;
import java.security.Principal;

@FieldDefaults(level = AccessLevel.PRIVATE, makeFinal = true)
@RestController @RequestMapping("/api/v1/admin/reviews")
@RequiredArgsConstructor @Validated

public class AdminReviewController {
    AdminReviewService service;

    @PreAuthorize("hasAuthority('REVIEW_VIEW')")
    @GetMapping
    public ApiResponse<PageResponse<AdminReviewResponse>> list(
            @RequestParam(defaultValue = "0") @Min(0) int page,
            @RequestParam(defaultValue = "100") @Min(1) @Max(100) int size) {
        return ApiResponse.success(PageResponse.from(service.list(PageRequest.of(page, size,
                Sort.by(Sort.Order.desc("createdAt"), Sort.Order.desc("id"))))));
    }

    @PreAuthorize("hasAuthority('REVIEW_DETAIL')")
    @GetMapping("/{id}")
    public ApiResponse<AdminReviewResponse> get(@PathVariable @Positive long id) {
        return ApiResponse.success(service.get(id));
    }

    @PreAuthorize("hasAuthority('REVIEW_EDIT')")
    @PutMapping("/{id}/reply")
    public ApiResponse<AdminReviewResponse> reply(@PathVariable @Positive long id,
            @Valid @RequestBody ReviewReplyRequest request, Principal principal) {
        return ApiResponse.success(service.reply(id, request, principal.getName()));
    }

    @PreAuthorize("hasAuthority('REVIEW_VISIBILITY_EDIT')")
    @PutMapping("/{id}/visibility")
    public ApiResponse<AdminReviewResponse> moderate(@PathVariable @Positive long id,
            @Valid @RequestBody ReviewModerationRequest request, Principal principal) {
        return ApiResponse.success(service.moderate(id, request, principal.getName()));
    }
}
