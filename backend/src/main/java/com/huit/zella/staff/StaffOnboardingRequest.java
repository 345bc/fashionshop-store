package com.huit.zella.staff;

import jakarta.validation.constraints.*;
import java.time.LocalDate;

@com.fasterxml.jackson.annotation.JsonIgnoreProperties(ignoreUnknown = true)
public record StaffOnboardingRequest(
        @NotBlank(message = "Họ và tên không được để trống")
        @Size(max = 100, message = "Họ và tên không được vượt quá {max} ký tự")
        String fullName,

        @Size(max = 100, message = "Chức vụ không được vượt quá {max} ký tự")
        String position,

        @NotBlank(message = "Số điện thoại là bắt buộc")
            @Pattern(regexp = "^0[0-9]{9}$", message = "Số điện thoại phải gồm 10 chữ số và bắt đầu bằng 0")
        String phone,

        @NotNull(message = "Ngày vào làm là bắt buộc")
        @PastOrPresent(message = "Ngày vào làm không được nằm trong tương lai")
        LocalDate hiredDate,

        @NotBlank(message = "Tên đăng nhập không được để trống")
        @Size(max = 50, message = "Tên đăng nhập không được vượt quá {max} ký tự")
        String username,

        @NotBlank(message = "Email không được để trống")
        @Email(message = "Email không đúng định dạng")
        @Size(max = 100, message = "Email không được vượt quá {max} ký tự")
        String email,

        @NotBlank(message = "Mật khẩu không được để trống")
        @Size(min = 6, max = 50, message = "Mật khẩu phải có từ {min} đến {max} ký tự")
        String password
) {}
