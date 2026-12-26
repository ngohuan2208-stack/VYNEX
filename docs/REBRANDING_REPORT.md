# Báo cáo rebranding — VYNEX (Phase C)

## 1. Tổng quan

VYNEX là một sản phẩm riêng biệt, được rebrand và reengineer từ nguồn gốc **LiveContainer** (https://github.com/LiveContainer/LiveContainer, AGPL-3.0).

Tên sản phẩm: **VYNEX**
Tagline: **Run Beyond Limits.**
Bundle Identifier: **com.vynex.app**
Thể loại sản phẩm: iOS Application Virtualization & IPA Runtime
Môi trường phát triển: GitHub Codespaces
Môi trường build: GitHub Actions (macOS runners, Xcode)

## 2. Các thay đổi định danh sản phẩm

| Mục | Giá trị trước (LiveContainer) | Giá trị sau (VYNEX) |
|-----|------------------------------|---------------------|
| Tên ứng dụng (CFBundleDisplayName / CFBundleName) | LiveContainer | VYNEX |
| Bundle Identifier (PRODUCT_BUNDLE_IDENTIFIER) | com.kdt.livecontainer (theo xcconfig gốc) | com.vynex.app |
| URL scheme chính | livecontainer | vynex |
| URL scheme phụ | livecontainer2, livecontainer3 | vynex2, vynex3 |
| App Group chính | group.com.kdt.livecontainer... | group.com.vynex.app |
| Tên scheme Xcode chính | LiveContainer | VYNEX |
| Tên dự án Xcode | LiveContainer.xcodeproj | VYNEX.xcodeproj |
| Màu nền | — | #111318 (VYBackground) |
| Màu nền thứ cấp | — | #191D26 (VYSurface) |
| Màu chính | — | #536DFE (VYAccent) |
| Màu văn bản thứ cấp | — | #9299A8 (VYTextSecondary) |
| Màu trắng | — | #FFFFFF |
| Logo | livecontainer_icon.png | VX logo (VXLogo.png) |

## 3. Các tệp cấu hình đã cập nhật

- `xcconfigs/Global.xcconfig`: `VYNEX_BUNDLE_IDENTIFIER = com.vynex.app`, `APP_GROUP_VYNEX = group.com.vynex.app`
- `xcconfigs/VYNEX.xcconfig`: `PRODUCT_BUNDLE_IDENTIFIER = $(VYNEX_BUNDLE_IDENTIFIER)`
- `xcconfigs/LaunchAppExtension.xcconfig`: `com.vynex.app.LaunchAppExtension`
- `xcconfigs/LiveProcess.xcconfig`: `com.vynex.app.LiveProcess`
- `xcconfigs/ShareExtension.xcconfig`: `com.vynex.app.ShareExtension`
- `LiveContainer/Info.plist`: `CFBundleDisplayName = VYNEX`, `CFBundleName = VYNEX`, URL schemes `vynex/2/3`
- `Resources/Assets.xcassets/`: màu VYBackground, VYSurface, VYTextSecondary, VYAccent; ảnh VX logo
- `README.md`: viết lại làm quen VYNEX
- `VYNEX.xcodeproj/xcshareddata/xcschemes/*.xcscheme`: `ReferencedContainer` đã sửa từ `LiveContainer.xcodeproj` → `VYNEX.xcodeproj`

## 4. Các phần giữ nguyên (không thay đổi định danh nội bộ/runtime)

Những mã định danh sau **không** được thay đổi vì chúng là nhịp nhàng nội bộ của runtime, và việc đổi tên có thể gây ngại backward compatibility hoặc hỏng build:

- Entry symbol `_LiveContainerMainC` (`LiveContainer/main.c`)
- Tên framework nhịp bên trong (`LiveContainerShared.framework`, `TweakLoader.dylib`, `LiveContainerSwiftUI.framework`)
- Đường dẫn thư mục App Group `LiveContainer` (dùng để tương thích dữ liệu với SideStore/AltStore — được ghi nhận là đường dẫn tương thích cũ, không phải brand mới)
- Tên tham chiếu remote `upstream` trong `.git` (chỉ giữ làm tham chiếu, không đẩy modification lên)

## 5. Ghi nguồn và bản quyền

- VYNEX **không** tuyên bố rằng mã kế thừa được viết hoàn toàn bởi VYNEX.
- Bản quyền, thông báo giấy phép, và yêu cầu ghi nguồn của LiveContainer (AGPL-3.0) được bảo toàn.
- litehook (MIT), CydiaSubstrate (LICENSE riêng), SwiftASN1 (Apache 2.0), CFastFind (MIT) giữ nguyên thông báo giấy phép của mình.
- Xem thêm: `LICENSE`, `NOTICE`, `docs/REPOSITORY_AUDIT.md`.

## 6. Các tham chiếu upstream còn lại (để lại có lý do)

- `upstream` remote trong Git (tham chiếu nguồn gốc, không đẩy modification).
- Các link tài liệu hướng dẫn cũ của `livecontainer.github.io` trong README (tham khảo kỹ thuật, không phải branding VYNEX).
- Ghi cảm谢 các đóng góp viên cũ của LiveContainer trong `README.md` và `NOTICE`.

## 7. Kết luận

Rebranding VYNEX đã được thực hiện tại tất cả vị trí định diện sản phẩm, đồng thời bảo toàn định danh runtime nội bộ và tất cả yêu cầu pháp lý/giấy phép của nguồn gốc.
