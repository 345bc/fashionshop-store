package com.huit.zella.productvariant;

import com.huit.zella.common.api.ApiResponse;
import com.huit.zella.common.api.PageResponse;
import jakarta.validation.Valid;
import lombok.AccessLevel;
import lombok.RequiredArgsConstructor;
import lombok.experimental.FieldDefaults;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Sort;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/v1/product-variant")
@RequiredArgsConstructor
@FieldDefaults(level = AccessLevel.PRIVATE, makeFinal = true)
public class ProductVariantController {
    ProductVariantService productVariantService;

    @PreAuthorize("hasAuthority('PRODUCT_VARIANT_VIEW')")
    @GetMapping
    public ApiResponse<PageResponse<ProductVariantResponse>> list(
            @RequestParam(required = false) String q,
            @RequestParam(required = false) Long productId,
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "15") int size,
            @RequestParam(defaultValue = "false") boolean groupByColor
    ) {
        int safeSize = Math.max(1, Math.min(size, 100));
        Sort sort = Sort.by(Sort.Direction.DESC, "id");
        if (groupByColor) {
            sort = Sort.by("color.id", "size.displayOrder").and(sort);
        }
        return ApiResponse.success(PageResponse.from(productVariantService.list(
                q,
                productId,
                PageRequest.of(Math.max(page, 0), safeSize, sort)
        )));
    }

    @PreAuthorize("hasAuthority('PRODUCT_VARIANT_DETAIL')")
    @GetMapping("/{id}")
    public ApiResponse<ProductVariantResponse> get(@PathVariable Long id) {
        return ApiResponse.success(productVariantService.get(id));
    }

    @PreAuthorize("hasAuthority('PRODUCT_VARIANT_CREATE')")
    @PostMapping
    public ResponseEntity<ApiResponse<ProductVariantResponse>> create(
            @Valid @RequestBody ProductVariantRequest request
    ) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(ApiResponse.success(productVariantService.create(request)));
    }

    @PreAuthorize("hasAuthority('PRODUCT_VARIANT_EDIT')")
    @PutMapping("/{id}")
    public ApiResponse<ProductVariantResponse> update(
            @PathVariable Long id,
            @Valid @RequestBody ProductVariantRequest request
    ) {
        return ApiResponse.success(productVariantService.update(id, request));
    }

    @PreAuthorize("hasAuthority('PRODUCT_VARIANT_DELETE')")
    @DeleteMapping("/{id}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void delete(@PathVariable Long id) {
        productVariantService.delete(id);
    }
}
