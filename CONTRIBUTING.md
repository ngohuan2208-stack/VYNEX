# Hướng dẫn đóng góp — VYNEX

Cảm ơn bạn quan tâm đến VYNEX. Dự án này là một ứng dụng iOS mã nguồn mở (AGPL-3.0), được xây dựng dựa trên nguồn gốc từ **LiveContainer** (AGPL-3.0).

## 1. Trước khi đóng góp

- Đọc `README.md` để hiểu VYNEX là gì.
- Đọc `docs/REPOSITORY_AUDIT.md` để hiểu cấu trúc nguồn gốc.
- Đọc `docs/KNOWN_LIMITATIONS.md` để biết các giới hạn do iOS đặt ra.
- Không tạo remote công khai mà không có sự cho phép của người dùng.

## 2. Quy trình làm việc (Git)

- Làm việc trên nhánh riêng, không trực tiếp trên `main`.
- Không force-push.
- Không xóa lịch sử upstream.
- Không đẩy modification lên repository upstream gốc (`LiveContainer/LiveContainer`).
- Sử dụng commit message mô tả rõ ràng, theo dạng: `Phase X: mô tả ngắn gọn`.

## 3. Quy tắc kỹ thuật (STRICT ENGINEERING RULES)

- Không tạo chức năng giả (no fake functionality).
- Không tạo thông tin thiết bị bịa đặt.
- Không hardcode giá trị dung lượng lưu trữ.
- Không hiển thị nút "hoàn thành" cho tính năng chỉ là giả mạo.
- Không thất bại lặng lẽ (no silent failures).
- Không xóa mã runtime tùy tiện.
- Không đưa ra đối tượng tương thích chưa được xác minh.
- Không dùng API private không cần thiết.
- Không xóa thông tin giấy phép bắt buộc.
- Không thay thế mass source code mà không xem xét.

## 4. Môi trường phát triển

- GitHub Codespaces (Linux) — chỉ dùng để soạn thảo code, tài liệu, workflow.
- Biên dịch iOS thực tế chạy trên GitHub Actions `macos-latest` (Xcode).
- Để build cục bộ: mở `VYNEX.xcodeproj` trong Xcode trên macOS, đặt `DEVELOPMENT_TEAM` thật trong `xcconfigs/Global.xcconfig`.

## 5. Cách gửi perubahan

1. Fork repository VYNEX (nếu bạn không có quyền viết trực tiếp).
2. Tạo nhánh tính năng từ `main`.
3. Thực hiện thay đổi, build và kiểm tra trên macOS.
4. Commit với thông đ beschrieb rõ ràng.
5. Mở Pull Request về nhánh `main`.

## 6. Giấy phép và ghi nguồn

VYNEX được cấp phép theo GNU AGPL-3.0. Mã kế thừa từ LiveContainer phải giữ nguyên bản quyền, thông tin giấy phép, và ghi nguồn gốc. Xem `LICENSE`, `NOTICE`, `docs/REBRANDING_REPORT.md`.

## 7. Báo cáo lỗi

Mở issue trên repository VYNEX, kèm:
- Phiên bản iOS và mẫu thiết bị.
- Các bước tái hiện.
- Nhật ký build (nếu có).
- Spec IPA (nếu liên quan đến nhập/chuẩn bị ứng dụng khách).
