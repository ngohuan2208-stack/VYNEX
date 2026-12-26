# GitHub Actions — VYNEX iOS Build (docs/GITHUB_ACTIONS.md)

## 1. Workflow

File: `.github/workflows/ios-build.yml`

### Kích hoạt
- Push đến nhánh `main`
- Pull request nhánh `main`
- `workflow_dispatch` (chạy thủ công)
- Tag phiên bản (`v*`)

### Môi trường
- `macos-latest` (Xcode hiện đại nhất có sẵn trên GitHub Actions)

### Các giai đoạn
1. Checkout repository VYNEX (với submodules)
2. Khởi tạo submodules (`litehook`)
3. Kiểm tra phiên bản Xcode
4. Resolve Swift Package dependencies
5. Validate dự án và scheme
6. Chạy các test có sẵn
7. Build cho iOS Simulator
8. Build cho thiết bị iOS chung (biên dịch không ký)
9. Archive và xuất IPA (khi có thông tin ký)
10. Báo cáo trạng thái ký
11. Upload artifact
12. Tạo bản tóm tắt build

## 2. Thông tin ký (Secrets)

| Secret | Mô tả |
|--------|-------|
| `IOS_CERTIFICATE_BASE64 | Certificate .p12 (base64) |
| `IOS_CERTIFICATE_PASSWORD` | Mật khẩu certificate |
| `IOS_PROVISIONING_PROFILE_BASE64` | Provisioning profile (base64) |
| `IOS_TEAM_ID` | Apple Developer Team ID |
| `IOS_EXPORT_OPTIONS` | Export Options plist (base64, tùy chọn) |

Thông tin này không bao giờ được hiển thị trong log build.

## 3. Khi không có thông tin ký

Nếu các secret ký không được cung cấp:
- Chỉ thực hiện biên dịch không ký (unsigned compilation) cho iOS Simulator và generic device.
- Báo cáo rõ ràng: "Unsigned build artifacts are NOT ready-to-install IPAs."
- Không giả vờ một artifact không ký là IPA sẵn sàng cài đặt.

## 4. Artifact

Mỗi bản build tạo artifact có tên duy nhất theo định dạng:
`vynex-build-{CẤU_HÌNH}-{RUN_ID}`

Chứa:
- Nhật ký build (simulator, thiết bị)
- Kết quả test (xccresult JSON)
- `VYNEX.xcarchive` (khi archive thành công)
- `VYNEX.ipa` (khi ký và xuất thành công)

## 5. Tải artifact xuống

1. Vào tab **Actions** của repository trên GitHub.
2. Chọn bản build (workflow run) muốn xem.
3. Trong phần **Artifacts**, nhấn vào tên artifact để tải ZIP về.

## 6. Ghi nhớ

VYNEX không giả đầy thông tin build. Nếu build thất bại, nguyên nhân sẽ được ghi nhận trong log và không được coi là thành công.
