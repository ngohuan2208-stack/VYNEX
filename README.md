<p align="center">
  <img src="screenshots/vynex_icon.png" alt="VYNEX Logo" width="128" />
</p>

<h1 align="center">VYNEX</h1>

<p align="center">
  <strong>Run Beyond Limits.</strong><br />
  Trình ảo hóa ứng dụng &amp; runtime chạy IPA trên iOS, xây dựng trên nền tảng mã nguồn mở <a href="https://github.com/LiveContainer/LiveContainer">LiveContainer</a>.
</p>

<p align="center">
  <a href="https://github.com/ngohuan2208-stack/VYNEX/actions/workflows/ios-build.yml">
    <img src="https://github.com/ngohuan2208-stack/VYNEX/actions/workflows/ios-build.yml/badge.svg" alt="iOS CI Build" />
  </a>
  <img src="https://img.shields.io/badge/Platform-iOS%20(iPhone%20%26%20iPad)-536DFE?style=flat-square&logo=apple&logoColor=white" alt="Platform iOS" />
  <img src="https://img.shields.io/badge/UI-SwiftUI%205--Tab-191D26?style=flat-square&logo=swift&logoColor=F05138" alt="SwiftUI" />
  <a href="LICENSE">
    <img src="https://img.shields.io/badge/License-AGPL--3.0-blue.svg?style=flat-square" alt="License AGPL-3.0" />
  </a>
  <a href="CONTRIBUTING.md">
    <img src="https://img.shields.io/badge/PRs-welcome-brightgreen.svg?style=flat-square" alt="PRs Welcome" />
  </a>
</p>

<p align="center">
  <a href="#tính-năng-nổi-bật">Tính năng</a> ·
  <a href="#bảng-màu-giao-diện">Giao diện</a> ·
  <a href="#cấu-trúc-dự-án">Cấu trúc</a> ·
  <a href="#xây-dựng--ci">Build &amp; CI</a> ·
  <a href="#tài-liệu-kỹ-thuật">Tài liệu</a> ·
  <a href="#giới-hạn-kỹ-thuật">Giới hạn</a> ·
  <a href="#đóng-góp">Đóng góp</a> ·
  <a href="#giấy-phép--ghi-nguồn">Giấy phép</a>
</p>

VYNEX kết hợp engine thực thi native của **LiveContainer** (Mach-O loader, `dyld` hooks, chế độ JIT / JIT-Less và container cô lập cho từng ứng dụng) với giao diện **SwiftUI 5 tab** được thiết kế lại, quy trình kiểm tra &amp; giải nén IPA thực tế bằng `libarchive`, công cụ sao lưu/khôi phục container dạng ZIP và **Device Information Center** đọc dữ liệu hoàn toàn qua public API của iOS.

> [!IMPORTANT]
> VYNEX **không** vượt rào kiểm tra chữ ký số (code signing) hay cơ chế sandbox của Apple. Xem chi tiết tại mục [Giới hạn kỹ thuật](#giới-hạn-kỹ-thuật).

## Tính năng nổi bật

| Nhóm tính năng | Mô tả chi tiết |
| :--- | :--- |
| **Giao diện native 5 tab** | `Home`, `Library`, `Import`, `Device` và `Settings` tối ưu cho cả iPhone lẫn iPad, hỗ trợ Dark/Light mode tự động. |
| **Nhập &amp; kiểm định IPA thực tế** | Chọn file qua Document Picker native, kiểm tra header ZIP dạng streaming, kiểm tra dung lượng trống thực trước khi giải nén bằng `libarchive`, đọc `Info.plist`/icon, kiểm tra slice Mach-O, cờ mã hóa FairPlay và xử lý trùng Bundle ID. |
| **Quản lý ứng dụng &amp; container** | Tìm kiếm, sắp xếp, lọc ứng dụng đã nhập; khởi chạy qua runtime gốc; xem metadata, kiến trúc Mach-O và entitlements; sao lưu/khôi phục container bằng file ZIP; gỡ bỏ ứng dụng an toàn. |
| **Device Information Center** | Hiển thị thông tin phần cứng qua public API (`utsname`, `sysctlbyname("kern.osversion")`), phân tích dung lượng bộ nhớ bất đồng bộ, theo dõi RAM vật lý so với bộ nhớ tiến trình VYNEX, cảnh báo memory pressure qua GCD và chẩn đoán JIT/runtime. |
| **Tự động hóa build iOS (CI)** | Workflow GitHub Actions (`.github/workflows/ios-build.yml`) trên `macos-latest` biên dịch iOS Simulator (`arm64`), Generic iOS Device (unsigned) và Release Archive / xuất IPA có chữ ký khi cấu hình đầy đủ chứng chỉ. |

## Bảng màu giao diện

| Vai trò | Mã màu | Mô tả |
| :--- | :--- | :--- |
| Background | `#111318` | Nền chính tối kỹ thuật |
| Surface | `#191D26` | Thẻ nội dung, panel và thanh điều hướng |
| Accent | `#536DFE` | Điểm nhấn chính, nút hành động và trạng thái active |
| Text Primary | `#FFFFFF` | Văn bản chính |
| Text Secondary | `#9299A8` | Nhãn phụ, chú thích và thông tin metadata |

## Cấu trúc dự án

```text
VYNEX/
├── VYNEX/                  # Native bootstrapper, Mach-O utilities, dyld & guest hooks
├── VYNEXSwiftUI/           # Giao diện SwiftUI 5 tab (Views/VYNEX/), Core services, models & signer
├── LiveProcess/            # Tiến trình phụ & handler hỗ trợ chạy đa nhiệm
├── LaunchAppExtension/     # App Intent / extension khởi chạy ứng dụng khách
├── ShareExtension/         # Extension chia sẻ & nhận file IPA từ ứng dụng khác
├── SideStoreSupport/       # Tích hợp hỗ trợ SideStore / JIT-Less
├── TweakLoader/            # Bộ nạp tweak trong container
├── litehook/               # Git submodule phục vụ Mach-O symbol rebinding
├── Resources/              # Assets, Localizable.xcstrings, CydiaSubstrate.framework & ngôn ngữ
├── docs/                   # Toàn bộ tài liệu kiến trúc, runtime, IPA import, CI & roadmap
├── reports/                # Báo cáo baseline build, source integrity & git integrity
└── .github/workflows/      # Quy trình build iOS & cập nhật nguồn tự động
```

## Xây dựng &amp; CI

### Build cục bộ trên macOS (Xcode)

```bash
git clone --recurse-submodules https://github.com/ngohuan2208-stack/VYNEX.git
cd VYNEX
open VYNEX.xcodeproj
```

1. Mở `xcconfigs/Global.xcconfig` và cấu hình `DEVELOPMENT_TEAM` hợp lệ của bạn.
2. Chọn thiết bị iOS thật (hoặc Simulator để kiểm tra giao diện/compile).
3. Nhấn **Build &amp; Run** (`⌘R`).

> [!TIP]
> Chi tiết cấu hình signing và biến môi trường trên GitHub Actions có tại [`docs/BUILDING.md`](docs/BUILDING.md) và [`docs/GITHUB_ACTIONS.md`](docs/GITHUB_ACTIONS.md).

### Build tự động qua GitHub Actions

Kho mã nguồn đi kèm sẵn workflow tại [`.github/workflows/ios-build.yml`](.github/workflows/ios-build.yml), chạy trên runner `macos-latest` để kiểm tra biên dịch iOS Simulator, Generic iOS Device (unsigned) và đóng gói Release Archive.

## Tài liệu kỹ thuật

| Tài liệu | Nội dung |
| :--- | :--- |
| [Architecture](docs/ARCHITECTURE.md) | Kiến trúc tổng thể &amp; luồng dữ liệu |
| [Runtime Engine](docs/RUNTIME.md) | Cách hoạt động của engine thực thi &amp; hooks |
| [IPA Import Pipeline](docs/IPA_IMPORT.md) | Quy trình kiểm tra, giải nén &amp; nhập IPA |
| [Device Information Center](docs/DEVICE_INFORMATION.md) | Cách lấy thông tin thiết bị bằng public API |
| [Building Locally](docs/BUILDING.md) | Hướng dẫn build cục bộ bằng Xcode |
| [GitHub Actions CI](docs/GITHUB_ACTIONS.md) | Hướng dẫn sử dụng workflow build tự động |
| [Testing &amp; Verification](docs/TESTING.md) | Quy trình kiểm thử &amp; xác minh |
| [Performance &amp; Stability](docs/PERFORMANCE.md) | Tối ưu hiệu năng &amp; độ ổn định |
| [Known Limitations](docs/KNOWN_LIMITATIONS.md) | Danh sách các giới hạn đã biết |
| [Rebranding Report](docs/REBRANDING_REPORT.md) | Báo cáo chuyển đổi thương hiệu từ LiveContainer |
| [Repository Audit](docs/REPOSITORY_AUDIT.md) | Báo cáo rà soát cấu trúc kho mã nguồn |
| [Engineering Roadmap](docs/VYNEX_ROADMAP.md) | Lộ trình phát triển kỹ thuật |

## Giới hạn kỹ thuật

- Chạy IPA khách yêu cầu **thiết bị iOS thật** và phải có bộ kích hoạt **JIT bên ngoài** hoặc **chứng chỉ nhà phát triển hợp lệ** cấu hình cho chế độ **JIT-Less**.
- **Không** hỗ trợ các file IPA từ App Store đang mã hóa **FairPlay**.
- **Không** hỗ trợ các entitlements bị Apple hạn chế (Push Notifications, iCloud, CarPlay, VPN).
- **Không** hỗ trợ thực thi ứng dụng khách trên iOS Simulator.

Xem đầy đủ tại [`docs/KNOWN_LIMITATIONS.md`](docs/KNOWN_LIMITATIONS.md).

## Đóng góp

Mọi đóng góp về báo cáo lỗi, tài liệu và Pull Request đều được hoan nghênh. Vui lòng đọc trước [`CONTRIBUTING.md`](CONTRIBUTING.md) để nắm quy trình nhánh Git, quy tắc kỹ thuật nghiêm ngặt (không tạo dữ liệu giả, không lỗi lặng lẽ) và chuẩn commit trước khi gửi PR.

- Báo lỗi chung: dùng mẫu **Bug Report** trong mục *Issues*.
- Lỗi tương thích IPA/iOS: dùng mẫu **Compatibility Issue**.
- Lỗi liên quan đến SideStore/JIT-Less: dùng mẫu **SideStore Issue**.

## Giấy phép &amp; Ghi nguồn

VYNEX được phân phối theo **GNU Affero General Public License v3.0 (AGPL-3.0)** — xem toàn văn giấy phép gốc tại [`LICENSE`](LICENSE) và thông báo bản quyền/thành phần bên thứ ba tại [`NOTICE`](NOTICE).

- **Bản quyền phần mở rộng &amp; tái thiết kế VYNEX**: Copyright © 2026 Huân Ngô (`ngohuan2208-stack`).
- **Dự án gốc**: VYNEX là sản phẩm phái sinh (derivative work) từ [LiveContainer](https://github.com/LiveContainer/LiveContainer) của Duy Tran (`khanhduytran0`) và các cộng tác viên LiveContainer. Toàn bộ thông báo bản quyền, nghĩa vụ giấy phép AGPL-3.0 và ghi công các thư viện bên thứ ba (`litehook`, `CydiaSubstrate`, `fishhook`, `SwiftASN1`, `CFastFind`) đều được bảo toàn đầy đủ.
