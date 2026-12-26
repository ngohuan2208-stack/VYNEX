# Lộ trình phát triển — VYNEX (docs/VYNEX_ROADMAP.md)

Trạng thái được phân loại thành 4 nhóm:
- **IMPLEMENTED** — đã triển khai và kiểm tra thực tế.
- **IN_PROGRESS** — đang triển khai.
- **BLOCKED** — bị chặn do giới hạn iOS / kỹ thuật.
- **NOT_STARTED** — chưa bắt đầu.

## IMPLEMENTED (Đã triển khai)
- Clone repository upstream LiveContainer (`8db9124`, main, AGPL-3.0).
- Nhánh phát triển riêng `vynex`, bảo toàn lịch sử upstream.
- Bundle Identifier `com.vynex.app` trong xcconfig.
- Tên hiển thị ứng dụng: VYNEX.
- URL schemes: vynex, vynex2, vynex3.
- App Group: group.com.vynex.app.
- App icon: VX logo (không tạo logo thay thế).
- Màu chủ đề VYNEX: #111318, #191D26, #536DFE, #FFFFFF, #9299A8.
- Scheme Xcode đã được sửa `ReferencedContainer` → `VYNEX.xcodeproj` (fix lỗi build).
- README viết lại làm quen VYNEX.
- NOTICE, CONTRIBUTING.md.
- GitHub Actions workflow `.github/workflows/ios-build.yml` (macos-latest).
- Báo cáo Phase A: GIT_INTEGRITY.md, REPOSITORY_STRUCTURE.md, BASELINE_BUILD.md.
- Báo cáo rebranding: docs/REBRANDING_REPORT.md.

## IN_PROGRESS (Đang triển khai)
- Thiết kế lại giao diện hoàn chỉnh (5 tab: Home, Library, Import, Device, Settings).
- Device Information Center (thông số thiết bị, lưu trữ, bộ nhớ, hệ thống).
- Luồng nhập IPA thực (document picker, kiểm tra lưu trữ, trích xuất metadata).
- Runtime states: Not Imported, Ready, Launching, Running, Stopped, Failed, Unsupported.
- Kiểm tra ổn định và hiệu năng (TESTING.md, PERFORMANCE.md).

## BLOCKED (Bị chặn)
- Biên dịch iOS thực tế trong Codespaces (Linux, không có Xcode / iOS SDK). → Chỉ build qua GitHub Actions `macos-latest`.
- Không thể chạy guest IPA trên iOS Simulator (hạn chế code signing). → Cần thiết bị thật.
- Mọi iOS private API không được sử dụng.

## NOT_STARTED (Chưa bắt đầu)
- Tests thực tế đã chạy thành công (TESTING.md ghi nhận test đã thực thi).
- Build artifact thực tế từ GitHub Actions (chưa có run nào thành công do chưa có signing credentials trên repository này).
- App Details page (Launch, Inspect, Manage data, Backup, Restore, Remove).
- Library search/sort/filter.
- Home dashboard với dữ liệu thực.
- Xác nhận build thành công trên GitHub Actions (cần signing secrets từ người dùng).

## Ghi chú
VYNEX không tuyên bố hoàn thành dựa trên việc sinh code alone. Tất cả tính năng phải được kiểm tra và build thực tế trước khi đánh dấu là IMPLEMENTED.
