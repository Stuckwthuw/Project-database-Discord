# Chuẩn hóa đến 3NF

Phân tích 19 quan hệ sau khi ánh xạ ERD. X → Y nghĩa là trong mọi trạng thái dữ liệu hợp lệ, hai dòng trùng X sẽ trùng Y. Khóa được xét theo ngữ nghĩa của bài, gồm cả khóa chính và khóa ứng viên khác. Mã kênh, vai trò, emoji, tin và tệp có phạm vi như mô hình quan hệ. Không giả định nickname, tên tệp hay tên người trên nền tảng ngoài là định danh toàn hệ thống.

## Ba bước trên dữ liệu Discord

**1NF.** Nếu User lưu `ConnectedAccounts = "GitHub:an-dev, Steam:an-play"` thì một ô chứa nhiều cặp. Phân rã thành AppUser và UserConnection; dữ liệu minh họa cho An có hai dòng liên kết. Các cột Body và Bio là từng giá trị văn bản.

**2NF.** Xét bảng nháp MembershipDraft(ServerID, UserID, ServerName, UserName, Nickname, JoinedAt, MemberStatus), khóa (ServerID, UserID). ServerID → ServerName và UserID → UserName là hai phụ thuộc bộ phận. Tách thông tin server sang DiscordServer và tên tài khoản sang AppUser. Ba thuộc tính của Joins ở lại ServerMember vì cần cả hai mã. Kết quả tránh sửa tên An ở nhiều dòng khi tài khoản đổi tên.

**3NF.** Giả sử InvitationDraft(InviteCode, ServerID, ServerName, CreatorID, CreatedAt, ExpiresAt, MaxUses) có khóa duy nhất InviteCode. Bảng ở 2NF nhưng có InviteCode → ServerID → ServerName. Tách ServerName về DiscordServer và giữ ServerID trong Invitation. Đổi tên server chỉ cần cập nhật một dòng; có thể tạo server trước lời mời đầu tiên và xóa lời mời cuối mà vẫn còn thông tin server. Hai ví dụ phân rã nối lại trên khóa của bảng được tham chiếu nên giữ được thông tin.

## Kiểm tra theo từng quan hệ

Trong bảng, K → A là cách viết gọn các phụ thuộc từ cả khóa K đến nhóm thuộc tính A. Với bảng chỉ có thuộc tính khóa, cột phụ thuộc ghi “chỉ gồm khóa”. Đối với khóa ứng viên bổ sung trong relational_model.md, từng khóa đó cũng xác định toàn bộ dòng.

| Bảng | PK (K) | Thuộc tính còn lại do K xác định | Căn cứ |
|---|---|---|---|
| AppUser | UserID | UserName, Email, PasswordHash, CreatedAt, AccountStatus | Tên đăng nhập và email đi cùng một tài khoản. Thiết kế giữ cặp này làm khóa ứng viên bổ sung. |
| UserProfile | ProfileID | UserID, Bio, AvatarURL | UserID duy nhất và bắt buộc, nên cũng xác định ProfileID, Bio và AvatarURL. |
| UserConnection | UserID, Platform, ExternalUserName | Chỉ gồm khóa | Bảng chỉ gồm các thành phần khóa. Một người có thể dùng nhiều nền tảng. |
| DiscordServer | ServerID | ServerName, CreatedAt, Description, OwnerID | Tên cùng thời điểm tạo là khóa ứng viên bổ sung. OwnerID chỉ tham chiếu người dùng. |
| ServerMember | ServerID, UserID | Nickname, JoinedAt, MemberStatus | Nickname, thời điểm tham gia và trạng thái thay đổi theo từng cặp người–server. |
| ServerRole | ServerID, RoleNo | RoleName, Color, PermissionDescription | RoleNo là mã cục bộ. Cùng số vai trò có thể mang tên và quyền khác nhau ở server khác. |
| MemberRole | ServerID, UserID, RoleNo | Chỉ gồm khóa | Bảng chỉ gồm các thành phần khóa. Tên vai trò được tra ở ServerRole. |
| Channel | ServerID, ChannelNo | ChannelName, CreatedAt, DisplayPosition, Kind, ParentNo | ChannelNo cục bộ trong server. ParentNo, Kind và vị trí mô tả một kênh. Tổ hợp server, tên và thời điểm tạo cũng là khóa ứng viên. |
| CategoryChannel | ServerID, ChannelNo | Chỉ gồm khóa | Quan hệ chỉ gồm khóa kế thừa. Sự hiện diện của dòng biểu thị một kênh danh mục. |
| MessageChannel | ServerID, ChannelNo | Chỉ gồm khóa | Supertype trung gian cho TextChannel và AnnouncementChannel; chỉ các channel loại T hoặc A có dòng tương ứng. |
| TextChannel | ServerID, ChannelNo | SlowModeSeconds | SlowModeSeconds mô tả đúng một kênh văn bản. |
| VoiceChannel | ServerID, ChannelNo | UserLimit, Bitrate | UserLimit và Bitrate có thể khác nhau giữa các kênh thoại. |
| AnnouncementChannel | ServerID, ChannelNo | AllowFollow | AllowFollow là thiết lập của riêng từng kênh thông báo. |
| ChatMessage | ServerID, ChannelNo, MessageNo | AuthorID, Body, SentAt, IsEdited, ReplyToNo | MessageNo cục bộ trong kênh. AuthorID tham chiếu thành viên; nickname được tra tại ServerMember. |
| Attachment | ServerID, ChannelNo, MessageNo, FileNo | FileName, StoragePath, FileType | FileNo cục bộ trong tin. Hai tin có thể cùng đính kèm tệp số 1 với tên và loại khác nhau. |
| ReactionType | Code | Chỉ gồm khóa | Danh mục chỉ có khóa Code. |
| Reaction | ServerID, ChannelNo, MessageNo, UserID, Code | ReactedAt | ReactedAt mô tả một lượt của đúng người, đúng tin và đúng loại cảm xúc. |
| Invitation | InviteCode | ServerID, CreatorID, CreatedAt, ExpiresAt, MaxUses | InviteCode xác định server, người tạo và thời hạn. Tên server và nickname được tra từ các bảng có thẩm quyền. |
| CustomEmoji | ServerID, EmojiNo | EmojiName, ImagePath, CreatedAt | EmojiNo chỉ duy nhất trong một server; ảnh và tên thuộc về từng emoji cụ thể. |

**Kết luận.** Theo những phụ thuộc nghiệp vụ đã nêu, các thuộc tính ngoài khóa phụ thuộc đầy đủ vào từng khóa ứng viên. Không có phụ thuộc bắc cầu qua một thuộc tính ngoài khóa dẫn đến một thuộc tính ngoài khóa khác. Cả 19 quan hệ đạt 3NF, đồng thời đạt 1NF và 2NF. Phân cấp ISA và tính hợp lệ của thành viên là các ràng buộc ngữ nghĩa riêng, được kiểm tra bằng FK và trigger. Nếu thay đổi phạm vi định danh (chẳng hạn MessageNo trở thành duy nhất toàn hệ thống), cần xác định lại khóa và kiểm tra lại kết luận.

## Đối chiếu thêm với BCNF trong repo mẫu

Với mọi phụ thuộc hàm không tầm thường X → A, 3NF yêu cầu X là siêu khóa hoặc A thuộc ít nhất một khóa ứng viên. BCNF yêu cầu X luôn là siêu khóa. Trong tập phụ thuộc đã xác định ở trên, mỗi vế trái của phụ thuộc không tầm thường là một khóa ứng viên hoặc chứa một khóa ứng viên. Chẳng hạn, cả ProfileID và UserID đều là khóa trong UserProfile. Ở Reaction, bộ (ServerID, ChannelNo, MessageNo, UserID, Code) xác định ReactedAt. Chỉ biết người và tin vẫn có thể nhận hai thời điểm khác nhau vì người đó dùng hai loại cảm xúc. Theo các giả định này, cả 19 quan hệ cũng thỏa BCNF. Kết luận dựa trên quy tắc áp dụng cho mọi dữ liệu hợp lệ, kể cả khi hai cột tình cờ có cùng giá trị trong bộ dữ liệu mẫu.
