package com.huit.zella.auth;

import com.huit.zella.common.exception.BusinessException;
import lombok.AccessLevel;
import lombok.RequiredArgsConstructor;
import lombok.experimental.FieldDefaults;
import com.huit.zella.common.api.ApiResponse;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import org.springframework.context.annotation.Profile;
import org.springframework.http.HttpStatus;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@FieldDefaults(level = AccessLevel.PRIVATE, makeFinal = true)
@RequiredArgsConstructor
@RestController
@RequestMapping("/api/v1/auth")
@Profile("jwt-auth")
public class JwtLoginController {
    UserService appUserService;
    PasswordEncoder passwordEncoder;
    RefreshTokenService refreshTokens;

    @PostMapping("/login")
    ApiResponse<CurrentUser> login(@Valid @RequestBody AuthLoginRequest request, HttpServletRequest servletRequest, HttpServletResponse response) {
        CurrentUser user = appUserService.authenticate(request.email(), request.password(), passwordEncoder);
        user = user.forStorefront();
        refreshTokens.issue(user, servletRequest, response);
        return ApiResponse.success(user, "Đăng nhập thành công");
    }

    @PostMapping("/admin/login")
    ApiResponse<CurrentUser> adminLogin(@Valid @RequestBody AuthLoginRequest request,
                                        HttpServletRequest servletRequest, HttpServletResponse response) {
        CurrentUser user = appUserService.authenticate(request.email(), request.password(), passwordEncoder);
        if (user.roles().stream().allMatch("USER"::equals)) {
            throw new BusinessException(
               HttpStatus.FORBIDDEN, "ADMIN_ACCESS_DENIED",
                    "Bạn không có quyền truy cập vào hệ thống Quản trị.");
        }
        if (user.roles().size() > 1) user = user.pendingRoleSelection();
        refreshTokens.issue(user, servletRequest, response);
        response.setHeader("Cache-Control", "no-store");
        return ApiResponse.success(user, "Đăng nhập thành công");
    }

    @PostMapping("/refresh")
    ApiResponse<CurrentUser> refresh(HttpServletRequest request, HttpServletResponse response) {
        return ApiResponse.success(refreshTokens.refresh(request, response));
    }

    @PostMapping("/select-role")
    ApiResponse<CurrentUser> selectRole(@Valid @RequestBody RoleSelectRequest selection,
                                        @org.springframework.security.core.annotation.AuthenticationPrincipal CurrentUser principal,
                                        HttpServletRequest request, HttpServletResponse response) {
        CurrentUser user = appUserService.requireById(principal.id()).withActiveRole(selection.role());
        refreshTokens.issue(user, request, response);
        response.setHeader("Cache-Control", "no-store");
        return ApiResponse.success(user, "Đã chuyển vai trò");
    }

    record RoleSelectRequest(
            @NotBlank(message = "Vai trò không được để trống")
            String role
    ) {
    }

    @PostMapping("/register")
    ApiResponse<CurrentUser> register(@Valid @RequestBody AuthRegisterRequest request, HttpServletResponse response) {
        CurrentUser user = appUserService.register(request.email(), request.username(), request.password(), request.fullName(), request.phone(), passwordEncoder);
        return ApiResponse.success(user, "Đăng ký thành công");
    }

    record AuthLoginRequest(
            @NotBlank(message = "Email là bắt buộc")
            @Email(message = "Email không hợp lệ")
            String email,

            @NotBlank(message = "Mật khẩu là bắt buộc")
            String password
    ) { }

    record AuthRegisterRequest(
            @NotBlank(message = "Email là bắt buộc")
            @Email(message = "Email không hợp lệ")
            String email,

            @NotBlank(message = "Mật khẩu là bắt buộc")
            String password,

            @NotBlank(message = "Tên là bắt buộc")
            String username,

            @NotBlank(message = "Họ và tên là bắt buộc")
            String fullName,

            String phone
    ) { }
}
