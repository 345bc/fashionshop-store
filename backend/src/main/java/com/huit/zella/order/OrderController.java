package com.huit.zella.order;

import org.springframework.data.domain.Sort;
import org.springframework.data.domain.PageRequest;

import com.huit.zella.common.api.PageResponse;

import com.huit.zella.auth.CurrentUser;
import com.huit.zella.common.api.ApiResponse;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import lombok.AccessLevel;
import lombok.experimental.FieldDefaults;
import lombok.RequiredArgsConstructor;
import org.springframework.http.*;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;

@FieldDefaults(level = AccessLevel.PRIVATE, makeFinal = true)
@RestController
@RequestMapping("/api/v1/order")
@RequiredArgsConstructor

public class OrderController {
    OrderService orderService;
    public record OrderNoteRequest(
            @NotBlank(message = "Ghi chú không được để trống")
            @Size(max = 400, message = "Ghi chú không được vượt quá {max} ký tự")
            String note
    ) {}

    @PreAuthorize("hasAuthority('ORDER_VIEW')")
    @GetMapping
    public ApiResponse<PageResponse<OrderResponse>> list(
            @RequestParam(required = false) String q,
            @RequestParam(required = false) String status,
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "20") int size
    ) {
        int safeSize = Math.max(1, Math.min(size, 100));
        return ApiResponse.success(PageResponse.from(orderService.list(
                q, status,
                PageRequest.of(Math.max(page, 0), safeSize, Sort.by(Sort.Direction.DESC, "id"))
        )));
    }

    @PreAuthorize("hasAuthority('ORDER_DETAIL')")
    @GetMapping("/{id}")
    public ApiResponse<OrderResponse> get(@PathVariable Long id) { return ApiResponse.success(orderService.get(id)); }

    @PreAuthorize("hasAuthority('ORDER_CREATE')")
    @PostMapping
    public ResponseEntity<ApiResponse<OrderResponse>> create(@Valid @RequestBody OrderRequest request,
            @AuthenticationPrincipal CurrentUser actor) {
        return ResponseEntity.status(HttpStatus.CREATED).body(ApiResponse.success(orderService.create(request, actor.id())));
    }

    @PreAuthorize("hasAuthority('ORDER_SHIP')")
    @PostMapping("/{id}/ship")
    public ApiResponse<OrderResponse> ship(@PathVariable Long id, @AuthenticationPrincipal CurrentUser actor) {
        return ApiResponse.success(orderService.ship(id, actor.id()));
    }

    @PreAuthorize("hasAuthority('ORDER_DELIVER')")
    @PostMapping("/{id}/deliver")
    public ApiResponse<OrderResponse> deliver(@PathVariable Long id, @AuthenticationPrincipal CurrentUser actor) {
        return ApiResponse.success(orderService.deliver(id, actor.id()));
    }

    @PreAuthorize("hasAuthority('ORDER_CANCEL')")
    @PostMapping("/{id}/cancel")
    public ApiResponse<OrderResponse> cancel(@PathVariable Long id, @Valid @RequestBody OrderNoteRequest request,
            @AuthenticationPrincipal CurrentUser actor) {
        return ApiResponse.success(orderService.cancel(id, request.note(), actor.id()));
    }

    @PreAuthorize("hasAuthority('ORDER_REFUNDED')")
    @PostMapping("/{id}/refunded")
    public ApiResponse<OrderResponse> refunded(@PathVariable Long id, @Valid @RequestBody OrderNoteRequest request,
            @AuthenticationPrincipal CurrentUser actor) {
        return ApiResponse.success(orderService.refunded(id, request.note(), actor.id()));
    }
}
