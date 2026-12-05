package com.huit.zella.cart;

import com.huit.zella.auth.CurrentUser;
import com.huit.zella.common.api.ApiResponse;
import jakarta.validation.Valid;
import jakarta.validation.constraints.*;
import lombok.AccessLevel;
import lombok.experimental.FieldDefaults;
import lombok.RequiredArgsConstructor;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;

@FieldDefaults(level = AccessLevel.PRIVATE, makeFinal = true)
@RestController
@RequestMapping("/api/v1/cart")
@RequiredArgsConstructor
public class CartController {
    CartService cartService;

    @PreAuthorize("hasAuthority('STOREFRONT_CART_VIEW')")
    @GetMapping
    public ApiResponse<CartResponse> get(@AuthenticationPrincipal CurrentUser user) {
        return ApiResponse.success(cartService.get(user.id()));
    }

    @PreAuthorize("isAnonymous() or hasAuthority('STOREFRONT_CART_QUOTE')")
    @PostMapping("/quote")
    public ApiResponse<CartResponse> quote(@Valid @RequestBody CartQuoteRequest request) {
        return ApiResponse.success(cartService.quote(request.items()));
    }

    @PreAuthorize("hasAuthority('STOREFRONT_CART_ITEM_ADD')")
    @PostMapping("/items")
    public ApiResponse<CartResponse> add(@AuthenticationPrincipal CurrentUser user, @Valid @RequestBody CartItemRequest request) {
        return ApiResponse.success(cartService.add(user.id(), request));
    }


    @PreAuthorize("hasAuthority('STOREFRONT_CART_ITEM_UPDATE')")
    @PatchMapping("/items/{variantId}")
    public ApiResponse<CartResponse> update(@AuthenticationPrincipal CurrentUser user, @PathVariable Long variantId, @Valid @RequestBody CartItemQuantityRequest request) {
        return ApiResponse.success(cartService.update(user.id(), variantId, request.quantity()));
    }

    @PreAuthorize("hasAuthority('STOREFRONT_CART_ITEM_REMOVE')")
    @DeleteMapping("/items/{variantId}")
    public ApiResponse<CartResponse> remove(@AuthenticationPrincipal CurrentUser user, @PathVariable Long variantId) {
        return ApiResponse.success(cartService.remove(user.id(), variantId));
    }

    @PreAuthorize("hasAuthority('STOREFRONT_CART_ITEM_REPLACE')")
    @PutMapping("/items/{variantId}")
    public ApiResponse<CartResponse> replace(@AuthenticationPrincipal CurrentUser user, @PathVariable Long variantId, @Valid @RequestBody CartItemRequest request) {
        return ApiResponse.success(cartService.replace(user.id(), variantId, request));
    }

    @PreAuthorize("hasAuthority('STOREFRONT_CART_CLEAR')")
    @DeleteMapping("/items")
    public ApiResponse<CartResponse> clear(@AuthenticationPrincipal CurrentUser user) {
        return ApiResponse.success(cartService.remove(user.id(), null));
    }

    @PreAuthorize("hasAuthority('STOREFRONT_CART_MERGE')")
    @PostMapping("/merge")
    public ApiResponse<CartResponse> merge(@AuthenticationPrincipal CurrentUser user, @Valid @RequestBody CartMergeRequest request) {
        return ApiResponse.success(cartService.merge(user.id(), request));
    }

    public record CartItemQuantityRequest(
            @NotNull(message = "Số lượng là bắt buộc")
            @Min(value = 1, message = "Số lượng phải lớn hơn hoặc bằng {value}")
            @Max(value = 999, message = "Số lượng phải nhỏ hơn hoặc bằng {value}")
            Integer quantity
    ) {
    }
}
