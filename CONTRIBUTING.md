# Hướng dẫn đóng góp — VYNEX

Cảm ơn bạn đã quan tâm và muốn đóng góp cho **VYNEX**! Dự án này là ứng dụng iOS mã nguồn mở theo giấy phép **GNU AGPL-3.0**, được phát triển dựa trên nền tảng gốc **[LiveContainer](https://github.com/LiveContainer/LiveContainer)**.

Tài liệu này giúp bạn nắm nhanh cách báo lỗi, sửa code, tuân thủ quy tắc kỹ thuật và gửi Pull Request (PR) sạch sẽ.

## 1. Cần đọc trước khi bắt đầu

- [`README.md`](README.md) — Tổng quan kiến trúc, tính năng và cách build.
- [`docs/REPOSITORY_AUDIT.md`](docs/REPOSITORY_AUDIT.md) — Cấu trúc mã nguồn gốc và phần kế thừa.
- [`docs/KNOWN_LIMITATIONS.md`](docs/KNOWN_LIMITATIONS.md) — Các giới hạn kỹ thuật do iOS & Apple sandbox áp đặt.
- [`LICENSE`](LICENSE) và [`NOTICE`](NOTICE) — Nghĩa vụ bản quyền theo AGPL-3.0.

## 2. Quy trình Git & Gửi Pull Request

1. **Fork** repository `ngohuan2208-stack/VYNEX` (nếu bạn chưa có quyền ghi trực tiếp).
2. **Clone kèm submodule**:
   ```bash
   git clone --recurse-submodules https://github.com/<tai-khoan-cua-ban>/VYNEX.git
   cd VYNEX
   ```
3. **Tạo nhánh riêng từ `main`** (không commit trực tiếp lên `main`, không force-push lên nhánh chung):
   ```bash
   git checkout -b fix/mo-ta-ngan-gon
   ```
   Gợi ý tiền tố nhánh: `feat/`, `fix/`, `docs/`, `refactor/`, `ci/`.
4. **Thực hiện thay đổi và kiểm tra build** trên macOS (Xcode) hoặc qua GitHub Actions (`ios-build.yml`).
5. **Commit theo định dạng rõ ràng (Conventional Commits)**:
   ```text
   fix(device): avoid reading UIWindow.safeAreaInsets inside singleton init
   feat(import): validate free disk space before libarchive extraction
   docs(readme): update build instructions and license notice
   ```
6. **Mở Pull Request về nhánh `main` của VYNEX** — tuyệt đối **không** đẩy thay đổi riêng của VYNEX lên repository upstream gốc (`LiveContainer/LiveContainer`).
7. Không xóa lịch sử Git hoặc thông báo bản quyền của upstream.

## 3. Quy tắc kỹ thuật bắt buộc

Để giữ VYNEX trung thực, ổn định và dễ bảo trì, mọi PR cần tuân thủ các nguyên tắc sau:

- **Không chức năng giả**: không tạo nút bấm, trạng thái "hoàn thành" hoặc tiến trình mô phỏng cho tính năng chưa hoạt động thật.
- **Không bịa dữ liệu thiết bị**: mọi thông tin phần cứng, dung lượng lưu trữ, RAM đều phải đọc từ public API thực tế (không hardcode giá trị).
- **Không thất bại lặng lẽ**: luôn xử lý và hiển thị lỗi rõ ràng, dễ hiểu cho người dùng hoặc log chẩn đoán.
- **Tránh deadlock khởi tạo trên Main Thread**: không truy cập `UIWindow.safeAreaInsets` hoặc API buộc SwiftUI layout lại bên trong `init()` của các singleton như `VYNEXDeviceInfoService.shared`.
- **Không xóa mã runtime tùy tiện**: chỉ sửa đổi trong phạm vi cần thiết, tránh refactor hàng loạt không kèm kiểm thử.
- **Không lạm dụng private API** khi đã có public API tương đương.
- **Bảo toàn bản quyền**: không xóa header bản quyền, `LICENSE` hoặc `NOTICE` của dự án và bên thứ ba.

## 4. Môi trường phát triển & Kiểm thử

- **Linux / GitHub Codespaces**: phù hợp để chỉnh sửa code, tài liệu (`.md`), script và workflow CI.
- **Biên dịch iOS cục bộ (macOS)**:
  - Mở `VYNEX.xcodeproj` bằng Xcode.
  - Điền `DEVELOPMENT_TEAM` thật của bạn trong `xcconfigs/Global.xcconfig`.
  - Đảm bảo submodule đã cập nhật: `git submodule update --init --recursive`.
- **Biên dịch qua CI**: GitHub Actions chạy workflow [`.github/workflows/ios-build.yml`](.github/workflows/ios-build.yml) trên `macos-latest` để build Simulator (`arm64`), Generic iOS Device (unsigned) và Release Archive.

## 5. Checklist trước khi mở Pull Request

- [ ] Thay đổi tập trung đúng một vấn đề (PR gọn, dễ review).
- [ ] Đã kiểm tra không có lỗi compile hoặc warning mới bất thường.
- [ ] Đã tự kiểm tra giao diện / hành vi trên thiết bị thật (nếu liên quan tới runtime/JIT) hoặc ghi rõ phạm vi chưa test được.
- [ ] Không chứa thông tin nhạy cảm, chứng chỉ `.p12`, `.mobileprovision` hoặc `DEVELOPMENT_TEAM` cá nhân.
- [ ] Đã cập nhật tài liệu liên quan trong `docs/` hoặc `README.md` nếu có thay đổi hành vi.
- [ ] Đảm bảo tuân thủ giấy phép GNU AGPL-3.0.

## 6. Cách báo cáo lỗi (Issues)

Vui lòng mở Issue tại [github.com/ngohuan2208-stack/VYNEX/issues](https://github.com/ngohuan2208-stack/VYNEX/issues) bằng đúng mẫu có sẵn trong `.github/ISSUE_TEMPLATE/`:

- **`bug_report.yml`**: Lỗi chung, crash giao diện hoặc hành vi bất thường (đính kèm file crash `.ips` nếu có).
- **`compatibility_issue.yml`**: Lỗi tương thích khi nhập hoặc chạy IPA khách trên phiên bản iOS cụ thể.
- **`sidestore_issue.yml`**: Vấn đề liên quan tới SideStore hoặc chế độ JIT-Less.

Thông tin nên cung cấp trong mọi Issue:
- Phiên bản VYNEX (ví dụ `3.8.17`), đời máy (ví dụ `iPhone12,1`) và phiên bản iOS.
- Các bước tái hiện lỗi chi tiết.
- Nhật ký build hoặc file crash `.ips` (nếu có).
- Đặc điểm file IPA nếu lỗi xảy ra khi nhập/khởi chạy ứng dụng khách.

## 7. Quy ước giấy phép khi đóng góp

Bằng việc gửi Pull Request hoặc bản vá mã nguồn cho VYNEX, bạn đồng ý phát hành phần đóng góp của mình theo giấy phép **GNU Affero General Public License v3.0 (AGPL-3.0)** giống toàn bộ dự án.
