package com.huit.zella.promotion;

import com.huit.zella.common.api.ApiResponse;
import com.huit.zella.common.exception.BusinessException;
import com.huit.zella.productimage.ProductImageFileStorage;
import lombok.AccessLevel;
import lombok.experimental.FieldDefaults;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;

@FieldDefaults(level = AccessLevel.PRIVATE, makeFinal = true)
@RestController @RequestMapping("/api/v1/campaigns/images") @RequiredArgsConstructor

public class CampaignImageController {
    ProductImageFileStorage storage;
    public record CampaignImageResponse(
            String url
    ) {}
    @PreAuthorize("hasAuthority('CAMPAIGN_IMAGE_CREATE')")
    @PostMapping(consumes="multipart/form-data")
    public ApiResponse<CampaignImageResponse> upload(@RequestParam(value="file",required=false) MultipartFile file) {
        if(file==null) throw new BusinessException(HttpStatus.BAD_REQUEST,"IMAGE_REQUIRED","Vui lòng chọn ảnh hoặc video chương trình");
        return ApiResponse.success(new CampaignImageResponse(storage.storeCampaign(file).url()));
    }
}
