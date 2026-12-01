package com.huit.zella.post;

import com.huit.zella.common.api.ApiResponse;
import lombok.AccessLevel;
import lombok.experimental.FieldDefaults;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;
import java.util.List;

@FieldDefaults(level = AccessLevel.PRIVATE, makeFinal = true)
@RestController
@RequestMapping("/api/v1/posts/popular")
@RequiredArgsConstructor
public class PopularPostController {
    PopularPostService service;
    @GetMapping
    public ApiResponse<List<PopularPostService.PopularPost>> mostViewed(@RequestParam(defaultValue="1") int size) {
        int limit=Math.clamp(size,1,5);
        return ApiResponse.success(limit==1 ? service.mostViewed() : service.mostViewed(limit));
    }
}
