package com.huit.zella.chat;

import lombok.AccessLevel;
import lombok.experimental.FieldDefaults;
import com.huit.zella.common.api.ApiResponse;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import org.springframework.http.CacheControl;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;
import java.util.List;

@FieldDefaults(level = AccessLevel.PRIVATE, makeFinal = true)
@RestController 
@RequestMapping("/api/v1/chat")
public class ImageRecognitionController {
    ImageRecognitionService service;
    RecognitionCatalogService catalog;
    public ImageRecognitionController(ImageRecognitionService service, RecognitionCatalogService catalog) {
        this.service = service;
        this.catalog = catalog;
    }
    public record ImageRecognitionResponse(
            int width,
            int height,
            List<ImageRecognitionService.Detection> detections,
            List<RecognitionCatalogService.Suggestion> suggestions
    ) {}

    public record ImageRecognitionRequest(
            @NotBlank(message = "Hình ảnh không được để trống")
            @Size(max = 7_000_000, message = "Hình ảnh không được vượt quá {max} ký tự")
            String image
    ) {}

    @PreAuthorize("hasAuthority('STOREFRONT_IMAGE_RECOGNITION')")
    @PostMapping("/image-recognition")
    public ResponseEntity<ApiResponse<ImageRecognitionResponse>> predict(@Valid @RequestBody ImageRecognitionRequest request) {
        var result = service.predict(request.image());
        return ResponseEntity.ok().cacheControl(CacheControl.noStore()).body(ApiResponse.success(
                new ImageRecognitionResponse(result.width(), result.height(), result.detections(), catalog.suggest(result.detections()))));
    }
}
