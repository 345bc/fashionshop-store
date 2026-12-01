package com.huit.zella.orderreturn;

import jakarta.validation.constraints.*;

public record ReturnCompleteRequest(
        @NotBlank(message = "Phương thức hoàn tiền không được để trống")
        @Pattern(regexp = "CASH|BANK_TRANSFER|NO_REFUND", message = "Phương thức hoàn tiền không đúng định dạng")
        String refundMethod,

        @NotBlank(message = "Ghi chú không được để trống")
        @Size(max = 400, message = "Ghi chú không được vượt quá {max} ký tự")
        String note
) {}
