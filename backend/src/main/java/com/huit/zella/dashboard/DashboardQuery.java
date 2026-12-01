package com.huit.zella.dashboard;

import jakarta.validation.constraints.*;
import org.springframework.format.annotation.DateTimeFormat;
import java.time.*;
import java.time.temporal.ChronoUnit;

public record DashboardQuery(
        @NotNull(message = "Ngày bắt đầu là bắt buộc")
        @DateTimeFormat(iso = DateTimeFormat.ISO.DATE)
        LocalDate start,

        @NotNull(message = "Ngày kết thúc là bắt buộc")
        @DateTimeFormat(iso = DateTimeFormat.ISO.DATE)
        LocalDate end,

        Section section,

        @Size(max = 200, message = "Từ khóa tìm kiếm không được vượt quá {max} ký tự")
        String q,

        @Size(max = 100, message = "Danh mục không được vượt quá {max} ký tự")
        String category,

        @Pattern(regexp = "PENDING|CONFIRMED|SHIPPED|DELIVERED|CANCELLED|RETURNED", message = "Trạng thái không đúng định dạng")
        String status,

        @Min(value = 0, message = "Số trang phải lớn hơn hoặc bằng {value}")
        @Max(value = 1000000, message = "Số trang phải nhỏ hơn hoặc bằng {value}")
        Integer page,

        @Min(value = 1, message = "Số mục mỗi trang phải lớn hơn hoặc bằng {value}")
        @Max(value = 100, message = "Số mục mỗi trang phải nhỏ hơn hoặc bằng {value}")
        Integer size
) {
    public enum Section { overview, revenue, orders, returns, products, inventory, customers, purchases, promotions }
    public DashboardQuery {
        section = section == null ? Section.overview : section;
        q = q == null ? "" : q.strip();
        page = page == null ? 0 : page;
        size = size == null ? 10 : size;
    }

    @AssertTrue(message = "Khoảng ngày tối đa 366 ngày, ngày bắt đầu không sau ngày kết thúc và không vượt hôm nay")
    public boolean isValidRange() {
        return start == null || end == null || (!end.isBefore(start)
                && ChronoUnit.DAYS.between(start, end) <= 365
                && !end.isAfter(LocalDate.now(ZoneId.of("Asia/Ho_Chi_Minh"))));
    }

    public LocalDate previousStart() { return start.minusDays(ChronoUnit.DAYS.between(start, end) + 1); }
}
