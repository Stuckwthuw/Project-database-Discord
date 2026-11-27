# Discord Community Database · Part 1

**Đề tài** là quản lý các cộng đồng Discord. Một người dùng có thể tham gia nhiều server với nickname và vai trò riêng. Trong mỗi server, các kênh tổ chức hội thoại, tệp và cảm xúc. Hai cộng đồng mẫu là **Lớp CSDL** và **CLB Game**. Bình tham gia cả hai, nên có thể dùng chính dữ liệu của Bình để giải thích vì sao khóa thành viên cần cả ServerID và UserID.

## Nội dung bài nộp

1. **Thiết kế khái niệm.** [Sơ đồ Chen của nhóm](Chen_ERD.drawio.png). File PNG chứa dữ liệu draw.io, có thể mở trong diagrams.net để chỉnh sửa.
2. **Chuyển sang quan hệ.** [Ánh xạ thực thể, liên kết, PK, AK và FK](relational_model.md) và [sơ đồ quan hệ xem nhanh](Relational_Schema.svg). Tài liệu ánh xạ liệt kê từng FK ghép theo đúng thứ tự cột.
3. **Cài đặt trong SQL Server.** [project.sql](project.sql) tạo cơ sở dữ liệu DiscordPart1, 18 bảng, các khóa và trigger.
4. **Nạp dữ liệu.** [insert_data.sql](insert_data.sql) nạp dữ liệu vào đủ 18 bảng. Có 6 tài khoản, 2 server, 7 lượt tham gia, 11 kênh, 8 tin nhắn và 5 lượt thả cảm xúc.
5. **Khai thác dữ liệu.** [queries.sql](queries.sql) gồm 12 câu hỏi và truy vấn tương ứng.
6. **Chuẩn hóa.** [normalization.md](normalization.md) trình bày các phụ thuộc hàm, minh họa phân rã qua 1NF, 2NF, 3NF và kết luận cho từng bảng.

## Chạy trong SQL Server Management Studio

1. Kết nối một SQL Server 2016 trở lên bằng tài khoản được tạo CSDL. Mở [project.sql](project.sql), chạy toàn bộ file trên một kết nối. Script yêu cầu tên DiscordPart1 còn trống và cấu hình nested triggers được bật.
2. Chạy [insert_data.sql](insert_data.sql) một lần. Trigger tự tạo tư cách thành viên cho chủ sở hữu, kênh văn bản đầu tiên và bản ghi chuyên biệt của mỗi kênh.
3. Chạy [queries.sql](queries.sql). Đối chiếu 12 tập kết quả bên dưới.
4. Chạy [verify.sql](verify.sql) trên bộ dữ liệu vừa nạp. Các phép thử ghi dữ liệu đều dùng giao dịch có rollback. Kết quả cuối liệt kê từng quy tắc được kiểm tra.

## Đối chiếu kết quả truy vấn

| Câu | Nội dung | Kết quả trên dữ liệu mẫu |
|---|---|---|
| Q01 | Tài khoản và hồ sơ tùy chọn | 6 tài khoản, 3 tài khoản có hồ sơ |
| Q02 | Tài khoản ngoài của An | GitHub và Steam |
| Q03 | Nickname và vai trò của Bình | 2 vai trò ở Lớp CSDL, 1 dòng ở CLB Game với vai trò NULL |
| Q04 | Hội thoại trong kênh hoi-sql | 4 tin, tin 4 trả lời tin 2 |
| Q05 | Tệp của tin 3 | chen.png và keys.pdf |
| Q06 | Cảm xúc trên tin 2 | An thả 👍 và ❤️, Chi thả 👍 |
| Q07 | Đếm tin theo kênh | 6 kênh nhận được tin, gồm 2 kênh có 0 tin |
| Q08 | Server có ít nhất 3 thành viên | Lớp CSDL có 4, CLB Game có 3 |
| Q09 | Thành viên chưa gửi tin trong server của mình | Linh ở server 10, Chi ở server 20 |
| Q10 | Kênh con của HỌC TẬP | 2 kênh ở độ sâu 1 và 2 kênh ở độ sâu 2 |
| Q11 | Tin có nhiều lượt phản ứng nhất từng server | Server 10 có tin (4, 2) với 3 lượt, server 20 có tin (3, 1) với 1 lượt. Cặp số là (ChannelNo, MessageNo) |
| Q12 | Lời mời trong thời hạn lúc 12 giờ ngày 26/11/2026 | GAME-NIGHT và SQL-LAB |

## Quy ước thiết kế

- Các ID gạch dưới trên ERD là định danh chính. Theo cách đọc đề bài, cặp (UserName, Email) là khóa ứng viên của AppUser. Hai khóa ứng viên khác là (ServerName, CreatedAt) và (ServerID, ChannelName, CreatedAt).
- Các số vai trò, emoji và kênh có phạm vi trong server. Số tin có phạm vi trong kênh, số tệp có phạm vi trong tin. Cùng một số có thể xuất hiện ở nhiều phạm vi.
- Mỗi giá trị liên kết tài khoản ngoài là một cặp (Platform, ExternalUserName). Một người có thể lưu hai tài khoản khác tên trên cùng nền tảng.
- Mỗi kênh thuộc đúng một trong bốn loại và giữ loại đã chọn khi tạo. Thành viên có thể dùng nhiều loại cảm xúc trên một tin, mỗi loại một lần. Danh mục ReactionType và emoji riêng của server là hai đối tượng riêng theo ERD.
- MaxUses là giới hạn cấu hình của lời mời. Q12 lọc theo thời gian vì sơ đồ chưa ghi nhận từng lần sử dụng lời mời.

## Phạm vi kiểm tra

Bốn file SQL và phần định nghĩa của 8 trigger đã vượt qua kiểm tra cú pháp bằng Microsoft ScriptDom cho SQL Server 2016. Kết quả của 12 truy vấn được đối chiếu bằng cách chạy dữ liệu mẫu và truy vấn trên SQLite sau khi chuyển cú pháp tương ứng. Phiên làm việc chưa kết nối được với SQL Server để chạy toàn bộ script và kiểm tra hành vi trigger trên máy chủ. File verify.sql cung cấp các phép thử cho bước đó.

Cấu trúc bài tham khảo [QuangVinh2512/project_database](https://github.com/QuangVinh2512/project_database). Nội dung và dữ liệu minh họa được xây dựng theo ERD Discord đính kèm.
