# Discord Community Database · Part 1

**Đề tài** là quản lý các cộng đồng Discord. Một người dùng có thể tham gia nhiều server với nickname và vai trò riêng. Trong mỗi server, các kênh tổ chức hội thoại, tệp và cảm xúc. Hai cộng đồng mẫu là **Lớp CSDL** và **CLB Game**. Bình tham gia cả hai, nên có thể dùng chính dữ liệu của Bình để giải thích vì sao khóa thành viên cần cả ServerID và UserID.

## Nội dung bài nộp

1. **Thiết kế khái niệm.** [Sơ đồ Chen](Chen_ERD.drawio.png).
2. **Chuyển sang quan hệ.** [Relational model](Relational_Model.png), [ánh xạ thực thể, liên kết, PK, AK và FK](relational_model.md) và [bản xem dạng SVG](Relational_Schema.svg). Tài liệu ánh xạ liệt kê từng FK ghép theo đúng thứ tự cột.
3. **Cài đặt trong SQL Server.** [project.sql](project.sql) tạo cơ sở dữ liệu DiscordPart1, 19 bảng, các khóa và trigger.
4. **Nạp dữ liệu.** [insert_data.sql](insert_data.sql) nạp dữ liệu vào đủ 19 bảng. Có 6 tài khoản, 2 server, 7 lượt tham gia, 11 kênh, 8 tin nhắn và 5 lượt thả cảm xúc.
5. **Khai thác dữ liệu.** [queries.sql](queries.sql) gồm 12 câu hỏi và truy vấn tương ứng.
6. **Chuẩn hóa.** [normalization.md](normalization.md) trình bày các phụ thuộc hàm, minh họa phân rã qua 1NF, 2NF, 3NF và kết luận cho từng bảng.

## Chạy trong SQL Server Management Studio

1. Kết nối một SQL Server 2016 trở lên bằng tài khoản được tạo CSDL. Mở [project.sql](project.sql), chạy toàn bộ file trên một kết nối. Script yêu cầu tên DiscordPart1 còn trống và cấu hình nested triggers được bật.
2. Chạy [insert_data.sql](insert_data.sql) đúng một lần. Script không dùng transaction tường minh; nếu lỗi giữa chừng, dữ liệu do các lệnh đã thành công vẫn còn. Muốn nạp lại từ đầu, xóa DiscordPart1 rồi chạy lại bước 1 và file này. Trigger tự tạo tư cách thành viên cho chủ sở hữu, kênh văn bản đầu tiên và các dòng subtype tương ứng; `MessageChannel` gom Text/Announcement để FK của tin nhắn chỉ nhận hai loại này.
3. Chạy [queries.sql](queries.sql). Đối chiếu 12 tập kết quả bên dưới.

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

- Các thuộc tính gạch dưới trong relational model tạo PK như được liệt kê trong [relational_model.md](relational_model.md). `User.ProfileID` là FK tùy chọn và unique tới `UserProfile.ProfileID`, thể hiện quan hệ 1:1. `ConnectedAccounts` dùng khóa ghép (`UserID`, `Platform`, `ExternalUserName`) để một User có thể lưu nhiều tài khoản ngoài.
- Các số vai trò, emoji và kênh có phạm vi trong server. Số tin có phạm vi trong kênh, số tệp có phạm vi trong tin. Cùng một số có thể xuất hiện ở nhiều phạm vi.
- Mỗi tài khoản ngoài của User là một dòng trong `ConnectedAccounts`; cùng user có thể lưu nhiều tài khoản, kể cả trên cùng một nền tảng.
- Mỗi kênh thuộc đúng một trong bốn loại và giữ loại đã chọn khi tạo. Thành viên có thể dùng nhiều loại cảm xúc trên một tin, mỗi loại một lần. Danh mục ReactionType và emoji riêng của server là hai đối tượng riêng theo ERD.
- MaxUses là giới hạn cấu hình của lời mời. Q12 lọc theo thời gian vì sơ đồ chưa ghi nhận từng lần sử dụng lời mời.

## Phạm vi kiểm tra

Ba file SQL là `project.sql`, `insert_data.sql` và `queries.sql`. Số bảng, khóa và tên quan hệ được đối chiếu với relational model. Cần chạy ba file trên SQL Server Management Studio để kiểm tra toàn bộ cú pháp T-SQL và kết quả truy vấn trên máy chủ đích.

Cấu trúc bài tham khảo [QuangVinh2512/project_database](https://github.com/QuangVinh2512/project_database). Nội dung và dữ liệu minh họa được xây dựng theo ERD Discord đính kèm.
