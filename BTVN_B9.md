### Kết quả đo lường Bytes Processed (fact_order_items)

| Lần chạy | Lệnh thực thi | Bytes Processed (MB) |
| :--- | :--- | :---: |
| Lần 1 (Full-refresh) | dbt run --select fact_order_items --full-refresh | 23.8076 |
| Lần 2 (Incremental 1) | dbt run --select fact_order_items | 41.1649 |
| Lần 3 (Incremental 2) | dbt run --select fact_order_items | 41.1649 |

Nhận xét:
- Thay vì đọc ít byte hơn, cả hai lần chạy incremental (41.1649 MB) đều tiêu tốn nhiều hơn 17.3573 MB (tăng ~72.9%) so với lần chạy full-refresh (23.8076 MB).
- Bảng nguồn không được partition theo cột lọc: Bảng nguồn (order_items) không chia partition theo cột thời gian (updated_at/created_at), nên dù có điều kiện WHERE trong khối is_incremental(), BigQuery vẫn phải quét toàn bộ bảng nguồn (~23.81 MB) như lúc full-refresh.
- Lệnh MERGE phải quét thêm bảng đích: Khi chạy incremental với chiến lược merge, BigQuery phải đọc thêm dữ liệu hiện có của bảng đích fact_order_items (~17.36 MB) để tìm mốc thời gian MAX và đối chiếu unique_key nhằm cập nhật/chèn dữ liệu, khiến tổng dung lượng quét cộng dồn lên 41.1649 MB.
- Kích thước bảng nhỏ: Do tập dữ liệu mẫu có dung lượng nhỏ (vài chục MB) và chưa tối ưu partition/clustering trên bảng đích, chi phí quét phục vụ MERGE lớn hơn lợi ích của việc lọc dữ liệu tăng trưởng.
- Hai lần incremental bằng nhau: Giữa lần incremental thứ nhất và thứ hai không phát sinh dữ liệu mới ở nguồn, nên BigQuery thực thi cùng một kế hoạch quét trên bảng nguồn và bảng đích, dẫn đến mức tiêu thụ giữ nguyên ở 41.1649 MB.
- Kết luận tối ưu: Chiến lược incremental chỉ thực sự tiết kiệm chi phí hơn full-refresh khi bảng nguồn có dung lượng lớn và được partition đúng theo cột thời gian dùng để lọc dữ liệu mới.