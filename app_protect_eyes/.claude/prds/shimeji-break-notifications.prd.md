# Shimeji Break Notifications

## Problem
Người dùng máy tính khi tập trung làm việc cường độ cao thường dễ dàng bỏ qua các cảnh báo nghỉ mắt dạng văn bản hoặc âm thanh mặc định (như chuông báo Pomodoro). Khi âm thanh cảnh báo kết thúc, họ cũng dễ quên đi thời gian cần nghỉ ngơi. Việc tiếp tục nhìn màn hình mà không nghỉ ngơi gây mỏi mắt, suy giảm thị lực và làm giảm hiệu quả bảo vệ mắt của ứng dụng.

## Evidence
- Người dùng thực tế phản ánh: Khi sử dụng Pomodoro và chuông báo thông thường, họ thường bỏ qua chuông nếu đang bận làm việc quan trọng, và khi chuông tắt thì hoàn toàn quên mất thời gian nghỉ đó.

## Users
- **Primary**: Người dùng ứng dụng Protect Eyes AI muốn có cảnh báo sinh động, trực quan và khó bỏ qua để tự giác thực hiện việc nghỉ ngơi.
- **Not for**: Người dùng thích sự tối giản hoàn toàn, không muốn bất kỳ yếu tố chuyển động nào trên màn hình (đối tượng này có thể tắt tính năng Shimeji trong phần cài đặt).

## Hypothesis
We believe **hiển thị nhân vật hoạt hình tương tác (Shimeji) bò/đứng trên thanh Taskbar trong suốt thời gian nghỉ** will **giúp người dùng duy trì sự chú ý và hoàn thành đúng thời gian nghỉ ngơi** for **người làm việc trên máy tính**.
We'll know we're right when **tỷ lệ hoàn thành phiên nghỉ thành công tăng lên và giảm số lần bỏ qua thông báo nghỉ**.

## Success Metrics
| Metric | Target | How measured |
|---|---|---|
| Tỷ lệ hoàn thành phiên nghỉ thành công | > 80% số phiên cảnh báo | Đo bằng bộ đếm lưu trữ thống kê số lượng phiên thành công / cảnh báo được kích hoạt cục bộ trong ứng dụng |
| Sự hài lòng của người dùng về mức độ chú ý | Cải thiện rõ rệt | Phản hồi trực tiếp từ người dùng |

## Scope
**MVP**
- Tích hợp 1-2 nhân vật Shimeji mặc định (dạng ảnh động hoặc Sprite Sheets).
- Khi bắt đầu thời gian nghỉ ngơi (away timer), một cửa sổ trong suốt, Always-on-Top sẽ xuất hiện ngay phía trên thanh Taskbar hiển thị Shimeji đang đi lại, bò hoặc ngồi để thu hút sự chú ý.
- Cho phép nhấp chuột xuyên qua Shimeji (Click-through) để không cản trở việc nhấp vào các biểu tượng trên Taskbar khi cần thiết.
- Shimeji tự động biến mất khi hoàn thành phiên nghỉ (hết 20 giây nghỉ) hoặc khi người dùng quay lại làm việc.
- Thêm phần cấu hình trong giao diện Dashboard: Bật/Tắt Shimeji, Chọn nhân vật Shimeji từ danh sách có sẵn.

**Out of scope**
- Cho phép người dùng tự tải lên (import) tệp Shimeji tùy chỉnh cá nhân (Ví dụ: kéo thả thư mục hình ảnh Shimeji vào app) — *Hoãn lại để phát triển ở cột mốc sau nhằm đảm bảo tính ổn định của MVP.*
- Các hành động tương tác quá phức tạp như kéo thả Shimeji bằng chuột, Shimeji tương tác vật lý với các cửa sổ ứng dụng khác (trèo lên cửa sổ, ném cửa sổ...) — *Làm phức tạp hóa kỹ thuật không cần thiết đối với một ứng dụng bảo vệ sức khỏe.*

## Delivery Milestones
<!-- Business outcomes, not engineering tasks. /plan turns each into a plan. -->
<!-- Status: pending | in-progress | complete -->

| # | Milestone | Outcome | Status | Plan |
|---|---|---|---|---|
| 1 | Shimeji Taskbar Window Setup | Tạo cửa sổ overlay trong suốt, Always-on-Top, click-through định vị chuẩn xác ngay trên thanh Taskbar. | pending | — |
| 2 | Core Shimeji Animation & State Logic | Shimeji hiển thị chuyển động (đi lại, đứng yên, bò) ăn khớp với trạng thái của bộ đếm thời gian nghỉ ngơi (Timer Service) và tự động biến mất khi kết thúc nghỉ. | pending | — |
| 3 | Settings & Customization UI | Giao diện trong Dashboard cho phép bật/tắt Shimeji và chuyển đổi giữa 2 nhân vật mặc định. | pending | — |

## Open Questions
- [ ] Sử dụng định dạng ảnh nào tối ưu nhất cho hoạt ảnh Shimeji trong Flutter (GIF, APNG hay Sprite Sheets) để tiết kiệm tài nguyên CPU?
- [ ] Làm thế nào để định vị chính xác vị trí của thanh Taskbar trên Windows (bao gồm các trường hợp Taskbar ở trên/trái/phải hoặc ẩn tự động)?

## Risks
| Risk | Likelihood | Impact | Mitigation |
|---|---|---|---|
| Shimeji che mất các nút quan trọng trên thanh Taskbar | Trung bình | Thấp | Cài đặt thuộc tính click-through (cho phép click xuyên qua cửa sổ Shimeji) và giữ kích thước Shimeji ở mức nhỏ gọn (khoảng 48x48 hoặc 64x64 pixel). |
| Render cửa sổ trong suốt Always-on-Top gây tốn CPU/RAM | Thấp | Trung bình | Chỉ kích hoạt cửa sổ Shimeji trong thời gian nghỉ; hủy và giải phóng tài nguyên cửa sổ hoàn toàn khi người dùng làm việc bình thường. |

---
*Status: DRAFT — requirements only. Implementation planning pending via /plan.*
