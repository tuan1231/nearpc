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
- Tên và icon riêng

## Build
Tab **Actions** → **Build NearPC (Windows)** → **Run workflow**. Tải file ở mục **Artifacts** khi xong.

## Giấy phép
AGPL-3.0, giống RustDesk. Xem LICENSE. Bản quyền gốc: Purslane Tech Pte. Ltd. và những người đóng góp cho RustDesk.
