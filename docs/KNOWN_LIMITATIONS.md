# Giới hạn đã biết — VYNEX (docs/KNOWN_LIMITATIONS.md)

Dưới đây là các giới hạn thực tế của VYNEX do kiến trúc iOS và sandbox đặt ra. Danh sách này **không** bịa đặt và được lấy từ hành vi thực tế của nguồn gốc LiveContainer cũng như giới hạn hệ thống iOS.

## 1. Code signing & Provisioning
- Không phải mọi IPA đều có thể chạy. Ứng dụng khách cần được ký hoặc chạy trong môi trường JIT (khi có sẵn).
- VYNEX không bypass cơ chế bảo mật iOS bằng phương pháp không được hỗ trợ hoặc đánh�a.
- Cần Apple Developer Team ID và provisioning profile hợp lệ để ký ứng dụng trên thiết bị thật.

## 2. Entitlements & App Groups
- Entitlements của ứng dụng khách không được áp dụng cho ứng dụng chủ (host).
- App Groups, Keychain Access Groups, URL schemes phải được cấu hình cho `com.vynex.app` và các extension đi kèm.

## 3. Keychain
- 128 Keychain Access Groups được tạo trong `entitlements.xml` và phân bổ ngẫu nhiên cho mỗi container của cùng một ứng dụng.
- Thông tin nhạy cảm của ứng dụng khách có thể bị truy cập bởi bất kỳ build VYNEX nào — chỉ dùng build đáng tin cậy.

## 4. Extensions
- Ứng dụng extension không được hỗ trợ bên trong các ứng dụng khách (VYNEX chính được sandbox, SpringBoard không biết các ứng dụng được cài trong VYNEX, và chúng chiếm App ID).

## 5. Background execution & Push notification
- Thực thi trong nền (background execution) bị hạn chế theo quy tắc sandbox iOS.
- Thông báo push từ xa (remote push notification) không hoạt động cho ứng dụng khách.

## 6. JIT
- JIT không phải lúc nào cũng có sẵn. Khi JIT không có, tất cả executable đều được ký trên thiết bị.
- VYNEX không tuyên bố mọi IPA đều có thể chạy với JIT-less.

## 7. Sandbox
- Container của ứng dụng khách không bị sandbox (một ứng dụng khách có thể truy cập dữ liệu của ứng dụng khách khác).
- Quyền truy cập hệ thống bị giới hạn bởi sandbox iOS; VYNEX không dùng API private không cần thiết.

## 8. Thiết bị & Simulator
- Simulator iOS không thể chạy guest IPA do hạn chế code signing. Cần thiết bị iOS thật.
- Multitasking yêu cầu iOS/iPadOS 16.0+.

## 9. Thông tin thiết bị
- Một số thông tin hệ thống không thể lấy được đáng tin cậy do giới hạn sandbox; trong trường hợp đó, VYNEX hiển thị "Không có sẵn" thay vì bịa đặt giá trị.
- Dung lượng lưu trữ được tính từ API hệ thống thực tế, không hardcode.

## 10. Tương thích IPA
- Không phải mọi IPA đều chạy được trong VYNEX. Xem danh sách tương thích của upstream: https://github.com/LiveContainer/LiveContainer/labels/compatibility
- Nếu một ứng dụng không nằm trong danh sách, nó vẫn có thể chạy; nếu không chạy, hãy mở issue trên repository VYNEX.

## 11. Bản cao nhất
- Không xác nhận mọi tính năng đã hoạt động 100%. Các tính năng chưa hoàn tất được đánh dấu là "chưa hoàn tất" trong `docs/VYNEX_ROADMAP.md`.
