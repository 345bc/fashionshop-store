package com.huit.zella.post;

import jakarta.validation.constraints.*;

import java.time.Instant;

public record PostRequest(
        @NotNull(message = "Mã danh mục là bắt buộc")
        Long categoryId,

        @NotBlank(message = "Tiêu đề không được để trống")
        @Size(max = 255, message = "Tiêu đề không được vượt quá {max} ký tự")
        String title,

        @Size(max = 500, message = "Tóm tắt không được vượt quá {max} ký tự")
        String summary,

        @NotBlank(message = "Ảnh thu nhỏ không được để trống")
        @Size(max = 500, message = "Ảnh thu nhỏ không được vượt quá {max} ký tự")
        @Pattern(regexp = "https?://[^\\s]+", message = "Ảnh phải là URL http hoặc https")
        String thumbnail,

        @NotBlank(message = "Nội dung không được để trống")
        @Size(max = 100000, message = "Nội dung không được vượt quá {max} ký tự")
        String content,

        @NotNull(message = "Trạng thái là bắt buộc")
        PostStatus status,

        Instant publishedAt
) {
}
