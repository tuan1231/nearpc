# NearPC

App điều khiển máy tính từ xa cho Windows, phát triển từ [RustDesk](https://github.com/rustdesk/rustdesk) 024d2def16a17e120197edcfcf7d0a4df330b253 (1.5.5).
NearPC không phải sản phẩm của RustDesk.

## Thay đổi so với RustDesk
- FPS mặc định 144, chỉnh được tới 240 (bản gốc: 30, tối đa 120), áp dụng cho mọi mức chất lượng
- Giữ nhịp khung hình theo mốc thời gian cố định, để không hụt FPS
- Màn hình đứng yên ở FPS cao không còn làm app chuyển nhầm sang kiểu quay chậm (GDI)
- Máy chủ và khóa công khai riêng; không gửi dữ liệu về máy chủ của RustDesk khi không có máy chủ tài khoản
- Trả khung hình cho Windows ngay sau khi chép trong card đồ họa, để màn hình tần số quét cao không bị mất nửa số khung
- Máy xem tự tăng FPS tới mức đã đặt khi giải mã kịp, thay vì tự hạ theo tốc độ đo lúc GPU đang nhàn
- Đăng ký với máy chủ gắn sẵn qua TCP, vì máy chủ không nhận được UDP. Cần bản máy chủ trong thư mục `server`
- Giao diện riêng ở mọi cửa sổ trên máy tính: xanh dương đậm và trắng, thanh tiêu đề kiểu macOS, chọn máy ở cột trái rồi bấm Kết nối
- App chỉ dùng tiếng Việt và một tông màu; bỏ các mục chọn ngôn ngữ, sáng/tối, tài khoản và phím tắt của RustDesk
- Cửa sổ điều khiển không có thanh tiêu đề: mọi nút nằm trong một island kính mờ nhỏ ở mép trên, đưa chuột vào thì mở ra, kéo để dời cửa sổ, cất được thành icon
- Thông số cho biết trễ ở khâu nào: mạng, chờ giải mã hay giải mã; máy xem tự xả hàng khung hình đang chờ để hình không bị trễ dồn
- Mạng khựng một nhịp không còn bị hiểu nhầm là giải mã chậm, nên FPS không bị ghìm xuống nhiều giây
- Máy bị điều khiển xin Windows ưu tiên card đồ họa cho việc quay và nén hình, để game chiếm hết card không làm hình khựng
- Ba chế độ Game, Mượt (144 FPS) và Nét (60 FPS, màu 4:4:4), nhớ riêng cho từng máy. Chế độ Game tự giảm bitrate rồi giảm cỡ hình (100%, 75%, 50%) trước khi để tụt FPS
- Đo từng khâu mỗi giây: máy kia nén, mạng, chờ, giải mã, hiển thị. Nút "Sao chép số đo" chép lại và nói khâu nào chậm nhất
- Nối thẳng khi máy chủ không trả lời: máy xem nhớ danh tính và địa chỉ của máy đã từng kết nối, rồi nối vào cổng TCP 21120 của máy đó, luôn mã hóa và kiểm tra đúng máy. Tắt được trong Cài đặt → Bảo mật
- Tự cập nhật từ Releases của repo này thay vì của RustDesk. Repo phải để công khai thì app mới thấy bản mới
- Tên và icon riêng

## Build
Tab **Actions** → **Build NearPC (Windows)** → **Run workflow**. Tải file ở mục **Artifacts** khi xong.

## Phát hành
1. Tăng số cuối của `version` trong `Cargo.toml` và `Cargo.lock` (nằm trong `patches/app.patch`), ví dụ `1.5.6-1`. App so số này để biết có bản mới. Số cuối chỉ dùng được tới 9, sau `1.5.5-9` là `1.5.6-1`.
2. Build, rồi chạy **Publish release from a build** với tag là `v` cộng số đó.

Mã giao diện riêng nằm ở `overlay/flutter/lib/desktop/widgets/near`. Font Inter (`overlay/flutter/assets/fonts`) theo giấy phép OFL.

## Máy chủ
Xem [server/README.md](server/README.md).

## Giấy phép
AGPL-3.0, giống RustDesk. Xem LICENSE. Bản quyền gốc: Purslane Tech Pte. Ltd. và những người đóng góp cho RustDesk.
