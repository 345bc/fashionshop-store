# Quy tắc giao diện Zella Admin

## Màu và chữ

- Dùng token trong `lib/theme/app_theme.dart`. Nền ứng dụng dùng `surface`, panel và bảng dùng `background`, đường phân cách dùng `border`. Dùng `accent` cho nút chính hoặc viền focus, `selection` cho mục menu đang chọn.
- Dùng `success`, `warning`, `danger` và `info` theo nghĩa của trạng thái. Kèm nhãn hoặc biểu tượng có mô tả để người dùng nhận ra trạng thái mà không cần phân biệt màu.
- Source Serif 4 dành cho tiêu đề trang, tiêu đề lớn và nhận diện ZELLA. Be Vietnam Pro dành cho bảng, menu, biểu mẫu và nút. Lấy kiểu chữ từ `Theme.of(context).textTheme` để giữ cùng phân cấp giữa các màn hình.

## Bố cục và tương tác

- Màn hình danh sách dùng cùng trình tự gồm tiêu đề và hành động, tìm kiếm và bộ lọc, bảng, rồi phân trang. Dùng `FeatureHeader` và `FeatureToolbar` khi phù hợp.
- Dùng một hành động chính trong mỗi cụm. Khoảng cách giữa các hành động là 12 px, giữa tiêu đề và cụm hành động là 16 px. Khi vùng nội dung hẹp hơn 600 px, đưa các nút xuống dưới tiêu đề. Sidebar chuyển sang dạng biểu tượng khi cửa sổ hẹp hơn 1000 px.
- Giữ hover, focus bàn phím và trạng thái đang chọn dễ phân biệt. Nút chỉ có biểu tượng cần tooltip có tên hành động. Tôn trọng cài đặt giảm chuyển động của hệ thống.
- Phân biệt đang tải, chưa có dữ liệu, không có kết quả tìm kiếm, lỗi tải và thiếu quyền. Giữ bộ lọc khi thử tải lại. Hỏi xác nhận trước thao tác xóa và báo kết quả ngay sau thao tác.
