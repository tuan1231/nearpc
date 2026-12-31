# Máy chủ NearPC

Bản `hbbs` của [rustdesk-server](https://github.com/rustdesk/rustdesk-server) 1.1.17, commit `691a45e851f68fd7144d5936990a7f7eab9278b4`,
thêm đăng ký qua TCP cho máy chủ không nhận được UDP từ bên ngoài. Đăng ký qua UDP vẫn hoạt động như cũ.

- Máy gửi `RegisterPk` qua TCP 21116 và giữ kết nối mở. Máy chủ gửi yêu cầu kết nối qua chính kết nối đó.
- Máy chủ gửi gói rỗng mỗi 10 giây, máy trả lại gói rỗng. Quá 30 giây không có trả lời thì máy bị coi là ngoại tuyến.

## Tự khởi động lại khi bị treo

Docker chỉ chạy lại một dịch vụ khi nó thoát hẳn. `nearpc-watch` hỏi thật `hbbs` và `hbbr` mỗi phút. Dịch vụ nào không trả lời hai lần liền thì được khởi động lại. Dành cho máy chủ chạy bằng Docker Compose trong `/opt/remote-server`, với hai dịch vụ tên `hbbs` và `hbbr`.

```bash
curl -fsSL -o /tmp/nearpc-watch https://raw.githubusercontent.com/tuan1231/nearpc/main/server/nearpc-watch
python3 /tmp/nearpc-watch install
```

- Xem tình trạng và nhật ký: `nearpc-watch status`
- Gỡ: `nearpc-watch remove`

Lúc cài, hai dịch vụ chạy lại một lần để nhận thêm `compose.override.yml`: giới hạn nhật ký ở 30 MB mỗi dịch vụ, và khi máy thiếu bộ nhớ thì Linux tắt thứ khác trước. Công cụ này không khởi động lại cả máy.

## Build

```bash
git clone https://github.com/rustdesk/rustdesk-server && cd rustdesk-server
git checkout 691a45e851f68fd7144d5936990a7f7eab9278b4 && git submodule update --init
git apply /duong-dan/nearpc/server/tcp-registration.patch
cargo test --test tcp_registration
RUSTFLAGS="-C target-feature=+crt-static" cargo build --release --target x86_64-unknown-linux-gnu --bin hbbs
```

Giấy phép AGPL-3.0, giống bản gốc.
