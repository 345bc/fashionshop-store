package com.huit.zella.post;

import com.huit.zella.common.api.ApiResponse;
import com.huit.zella.productimage.ProductImageFileStorage;
import lombok.AccessLevel;
import lombok.experimental.FieldDefaults;
import lombok.RequiredArgsConstructor;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;

@FieldDefaults(level = AccessLevel.PRIVATE, makeFinal = true)
@RestController
@RequestMapping("/api/v1/admin/posts/images")
@RequiredArgsConstructor

public class PostImageController {
    ProductImageFileStorage storage;

    @PreAuthorize("hasAuthority('POST_IMAGE_CREATE')")
    @PostMapping(consumes = "multipart/form-data")
    public ApiResponse<PostImageResponse> upload(@RequestParam(value = "file", required = false) MultipartFile file) {
        if (file == null) {
            throw new com.huit.zella.common.exception.BusinessException(
                    org.springframework.http.HttpStatus.BAD_REQUEST, "IMAGE_REQUIRED", "Vui lòng chọn ảnh bìa");
        }
        var image = storage.storePost(file);
        return ApiResponse.success(new PostImageResponse(image.url()));
    }

    public record PostImageResponse(
            String url
    ) {}
}
