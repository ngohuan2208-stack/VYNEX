# Hướng dẫn build — VYNEX (docs/BUILDING.md)

## 1. Yêu cầu hệ thống

- macOS (Xcode 16+) — dùng cho biên dịch iOS thực tế.
- GitHub Actions `macos-latest` runner (dùng cho CI).
- Apple Developer Team ID thực (thay thế placeholder `AAAAA11111` trong `xcconfigs/Global.xcconfig`).

## 2. Clone repository

```bash
git clone --recurse-submodules <URL_REPO_VYNEX>
cd VYNEX
```

Lưu ý: submodule `litehook` là bắt buộc cho runtime. `fishhook` chỉ khai báo trong `.gitmodules` không có gitlink trong HEAD, do `git clone --recurse-submodules` sẽ chỉ khởi tạo `litehook`.

## 3. Mở và build trong Xcode

1. Mở `VYNEX.xcodeproj` bằng Xcode.
2. Chọn scheme `VYNEX` (hoặc `LiveProcess`, `LiveContainerSwiftUI` nếu cần).
3. Trong `xcconfigs/Global.xcconfig`, thay `DEVELOPMENT_TEAM[config=Debug] = AAAAA11111` bằng Team ID thật của bạn.
4. Chọn thiết bị iOS vật lý (giải pháp modèles không thể chạy guest IPA do hạn chế code signing).
5. Nhấn **Build & Run**.

## 4. Build qua command line (xcodebuild)

```bash
# Liệt schemes
xcodebuild -list -project VYNEX.xcodeproj

# Resolve dependencies
xcodebuild -resolvePackageDependencies -project VYNEX.xcodeproj -scheme VYNEX

# Build cho iOS Simulator
xcodebuild build -project VYNEX.xcodeproj -scheme VYNEX \
  -configuration Debug \
  -destination 'platform=iOS Simulator,name=iPhone 15,OS=latest'

# Build cho thiết bị iOS chung (không ký, chỉ dùng kiểm tra compile)
xcodebuild build -project VYNEX.xcodeproj -scheme VYNEX \
  -configuration Release \
  -destination 'generic/platform=iOS' \
  CODE_SIGN_IDENTITY="" CODE_SIGNING_REQUIRED=NO CODE_SIGNING_ALLOWED=NO
```

## 5. GitHub Actions

Workflow CI nằm tại `.github/workflows/ios-build.yml`:
- Kích hoạt khi push đến `main`, pull request, `workflow_dispatch`, và tag `v*`.
- Chạy trên `macos-latest`.
- Các giai đoạn: checkout, submodule, kiểm tra Xcode, resolve dependencies, validate scheme, chạy tests, build simulator, build thiết bị chung, archive + xuất IPA (khi có thông tin ký), upload artifact.
- Thông tin ký (IOS_CERTIFICATE_BASE64, IOS_CERTIFICATE_PASSWORD, IOS_PROVISIONING_PROFILE_BASE64, IOS_TEAM_ID, IOS_EXPORT_OPTIONS) được lưu dưới GitHub Secrets, không bao giờ hiển thị trong log.

## 6. Giới hạn của môi trường Codespaces

Codespaces chạy Linux, không có `xcodebuild`/`swift` hay iOS SDK. Do đó, không thể build hoặc chạy ứng dụng iOS trực tiếp trong Codespaces. Tất cả biên dịch iOS phải được thực hiện trên macOS (cục bộ hoặc qua GitHub Actions).
