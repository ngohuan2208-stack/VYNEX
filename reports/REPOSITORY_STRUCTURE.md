# Báo cáo cấu trúc repository — Phase A

## 1. Tổng quan tệp theo loại (theo `git ls-files`)

| Loại | Số lượng |
|------|----------|
| Swift (`.swift`) | 47 |
| Objective-C nguồn (`.m`) | 45 |
| Header Objective-C (`.h`) | 40 |
| Chuỗi bản địa hóa (`.strings`) | 39 |
| Ảnh (`.png`) | 20 |
| JSON (`.json`) | 15 |
| Plist (`.plist`) | 8 |
| GitHub Actions workflow (`.yml`) | 6 |
| Cấu hình Xcode (`.xcconfig`) | 5 |
| Scheme Xcode (`.xcscheme`) | 3 |
| Entitlements (`.entitlements`) | 3 |
| Mã C (`.c`) | 2 |
| Xcode workspace (`.xcworkspacedata`) | 1 |
| Asset catalog strings (`.xcstrings`) | 1 |
| Shell script (`.sh`) | 1 |
| Python (`.py`) | 1 |
| Dự án Xcode (`project.pbxproj`) | 1 |
| Git submodule (`.gitmodules`) | 1 |
| Giấy phép (`LICENSE`) | 1 |
| **Tổng số tệp được theo dõi** | **256** |

## 2. Thư mục chính

| Thư mục | Vai trò |
|---------|---------|
| `LiveContainer/` | Mã runtime cốt lõi (Mach-O, bootstrap, tweaks, hooks) |
| `LiveContainerSwiftUI/` | Giao diện SwiftUI và quản lý ứng dụng |
| `LiveProcess/` | App extension (JIT attach, multitasking) |
| `LaunchAppExtension/` | ExtensionKit / App Intents |
| `ShareExtension/` | Share sheet |
| `SideStoreSupport/` | Hỗ trợ tích hợp SideStore |
| `TweakLoader/ | Tiêm tweak (CydiaSubstrate) |
| `TestJITLess/ | Target JIT-less |
| `Resources/Assets.xcassets/` | App icon (VX logo), màu chủ đề VYNEX |
| `Resources/Frameworks/CydiaSubstrate.framework/` | Framework nhúng (có LICENSE riêng) |
| `xcconfigs/` | Cấu hình build (Bundle ID, team, app groups) |
| `VYNEX.xcodeproj/` | Dự án Xcode (đã đổi tên từ `LiveContainer.xcodeproj`) |
| `.github/workflows/` | GitHub Actions (cần tạo `ios-build.yml`) |
| `docs/` | Tài liệu dự án |
| `reports/` | Báo cáo xây dựng, tính toàn vẹn, cấu trúc |

## 3. Các tệp cấu hình quan trọng

| Tệp | Vai trò |
|-----|---------|
| `xcconfigs/Global.xcconfig` | `DEVELOPMENT_TEAM`, `VYNEX_BUNDLE_IDENTIFIER = com.vynex.app`, `APP_GROUP_VYNEX = group.com.vynex.app` |
| `xcconfigs/VYNEX.xcconfig` | `PRODUCT_BUNDLE_IDENTIFIER = $(VYNEX_BUNDLE_IDENTIFIER)` |
| `xcconfigs/LaunchAppExtension.xcconfig` | Bundle ID mở rộng: `com.vynex.app.LaunchAppExtension` |
| `xcconfigs/LiveProcess.xcconfig` | Bundle ID mở rộng: `com.vynex.app.LiveProcess` |
| `xcconfigs/ShareExtension.xcconfig` | Bundle ID mở rộng: `com.vynex.app.ShareExtension` |
| `entitlements.xml` | App groups, keychain access groups (128 nhóm), application-identifier |
| `LiveContainer/Info.plist` | `CFBundleDisplayName = VYNEX`, URL schemes `vynex/2/3` |
| `VYNEX.xcodeproj/xcshareddata/xcschemes/VYNEX.xcscheme` | Scheme chính (đã sửa `ReferencedContainer` → `VYNEX.xcodeproj`) |

## 4. Submodule

| Submodule | URL | Trạng thái |
|-----------|-----|------------|
| `litehook` | `https://github.com/LiveContainer/litehook` | Đã checkout tại `a7e9f599...` (MIT) |
| `fishhook` | `https://github.com/LiveContainer/fishhook` | Chỉ có trong `.gitmodules`, không có gitlink trong HEAD (stale) |

## 5. GitHub Actions hiện có (upstream)

- `.github/workflows/build.yml` — dùng runner tự hoạt động `xcode-27`, không khả dụng trên macOS tiêu chuẩn.
- `.github/workflows/update_source.yml` — cập nhật nguồn ban đêm.

VYNEX phải tạo workflow mới `.github/workflows/ios-build.yml` chạy trên `macos-latest`.

## 6. Kết luận

Nguồn gốc đầy đủ và nhất quán với repository công thức tại commit `8db9124`. Chỉ có hạn chế môi trường: không thể biên dịch iOS thực tế trên Linux Codespaces; phải triển khai qua GitHub Actions macOS runner.
