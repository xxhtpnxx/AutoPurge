# AutoPurge

Tweak + app (rootless, Dopamine, iOS 15–16) tự động xoá ảnh theo thời gian.

- Ảnh chụp màn hình / ảnh thường / video: xoá khi cũ hơn N ngày (0 = tắt)
- Giữ ảnh Yêu thích, ảnh Ẩn, album được bảo vệ
- Tìm ảnh theo ngày trong album (chia sẻ / xoá), nút 📅 nổi trong app Ảnh
- Tìm ảnh trùng (y hệt / rất giống / giống), tự giữ ảnh tốt nhất mỗi nhóm
- Xoá theo khoảng ngày (từ ngày … đến ngày …, lọc ảnh / chụp màn hình / video)
- Tự dọn khi mở app Ảnh (giới hạn số giờ giữa các lần và số ảnh mỗi lần)
- Ảnh xoá vào "Đã xoá gần đây" (khôi phục được 30 ngày)

## Build
Push lên GitHub → tab Actions → tải artifact `AutoPurge-deb`.
Hoặc local: `make package FINALPACKAGE=1` (cần Theos).
