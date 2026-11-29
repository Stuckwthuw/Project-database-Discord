# Chuẩn hóa relational model Discord

Phân tích đúng 19 quan hệ trong ảnh [Relational_Model.png](Relational_Model.png) và triển khai trong [project.sql](project.sql). `Joins` và `HoldsRole` là các quan hệ M:N; `ConnectedAccounts` lưu thuộc tính đa trị của User. Cả ba đều có trong relational model và được triển khai đúng một lần. SQL không tạo thêm bảng ngoài 19 quan hệ này.

`K → A` nghĩa là khóa K xác định các thuộc tính A trong mọi dữ liệu hợp lệ. Các mã cục bộ trong mô hình dùng khóa ghép với khóa của chủ sở hữu.

## Từ ERD sang các quan hệ trong mô hình

- **1NF:** Mỗi ô chứa một giá trị. Một người có hai tài khoản ngoài được lưu thành hai dòng riêng trong `ConnectedAccounts`, không ghép thành chuỗi trong một ô.
- **2NF:** Với mỗi quan hệ có khóa ghép, thuộc tính không khóa phụ thuộc vào toàn bộ khóa. Ví dụ `RoleName`, `Color` và `PermissionDescription` phụ thuộc vào cả (`ServerID`, `RoleNo`); `Nickname`, `JoinedAt` và `MemberStatus` phụ thuộc vào cả (`ServerID`, `UserID`) trong `Joins`.
- **3NF:** Thông tin mô tả User, Server, Role, Channel, Message và ReactionType được lưu tại quan hệ tương ứng. Các bảng quan hệ chỉ lưu định danh tham gia cùng thuộc tính của chính quan hệ đó; chúng không lặp lại tên user/server/role để tra cứu.

## Kiểm tra từng quan hệ

| Quan hệ | PK | Thuộc tính không khóa và phụ thuộc | Nhận xét chuẩn hóa |
|---|---|---|---|
| `User` | `UserID` | `UserName`, `Email`, `PasswordHash`, `CreatedAt`, `AccountStatus`, `ProfileID` | Các thuộc tính tài khoản và mã profile tùy chọn phụ thuộc vào UserID. `ProfileID` là FK unique khi khác NULL. |
| `UserProfile` | `ProfileID` | `Bio`, `AvatarURL` | ProfileID xác định phần thông tin hồ sơ. |
| `ConnectedAccounts` | (`UserID`, `Platform`, `ExternalUserName`) | Không có thuộc tính ngoài khóa | Một dòng là một tài khoản ngoài cụ thể của một user. |
| `Server` | `ServerID` | `ServerName`, `CreatedAt`, `Description`, `OwnerID` | Không sao chép tên hoặc mô tả user sang Server. |
| `Joins` | (`ServerID`, `UserID`) | `Nickname`, `JoinedAt`, `MemberStatus` | Thuộc tính membership phụ thuộc vào toàn bộ cặp server-user. |
| `Role` | (`ServerID`, `RoleNo`) | `RoleName`, `Color`, `PermissionDescription` | RoleNo có phạm vi trong server; ServerID là một phần khóa. |
| `HoldsRole` | (`ServerID`, `UserID`, `RoleNo`) | Không có thuộc tính ngoài khóa | Mỗi dòng gắn một role của server cho một user đã tham gia server đó. |
| `CustomEmoji` | (`ServerID`, `EmojiNo`) | `EmojiName`, `ImagePath`, `CreatedAt` | EmojiNo có phạm vi trong server. |
| `Channel` | (`ServerID`, `ChannelNo`) | `ChannelName`, `CreatedAt`, `DisplayPosition`, `Kind`, `ParentNo` | ChannelNo có phạm vi trong server; ParentNo là FK tùy chọn trong cùng server. |
| `CategoryChannel` | (`ServerID`, `ChannelNo`) | Không có thuộc tính ngoài khóa | Khóa kế thừa từ Channel; đánh dấu loại Category. |
| `MessageChannel` | (`ServerID`, `ChannelNo`) | Không có thuộc tính ngoài khóa | Khóa kế thừa từ Channel; cha chung cho Text và Announcement. |
| `TextChannel` | (`ServerID`, `ChannelNo`) | `SlowModeSeconds` | Thuộc tính phụ thuộc vào khóa subtype của channel. |
| `AnnouncementChannel` | (`ServerID`, `ChannelNo`) | `AllowFollow` | Thuộc tính phụ thuộc vào khóa subtype của channel. |
| `VoiceChannel` | (`ServerID`, `ChannelNo`) | `UserLimit`, `Bitrate` | Thuộc tính phụ thuộc vào khóa subtype của channel. |
| `Message` | (`ServerID`, `ChannelNo`, `MessageNo`) | `SenderID`, `Body`, `SentAt`, `IsEdited`, `ParentMessageNo` | MessageNo có phạm vi trong channel; parent nullable và thuộc cùng channel. |
| `Attachment` | (`ServerID`, `ChannelNo`, `MessageNo`, `FileNo`) | `FileName`, `StoragePath`, `FileType` | FileNo có phạm vi trong message. |
| `ReactionType` | `Code` | Không có thuộc tính ngoài khóa | Danh mục các loại reaction. |
| `ReactsWith` | (`ServerID`, `ChannelNo`, `MessageNo`, `UserID`, `Code`) | `ReactedAt` | Lượt reaction được xác định bởi đúng message, user và code. |
| `Invitation` | `InviteCode` | `ServerID`, `UserID`, `CreatedAt`, `ExpiresAt`, `MaxUses` | InviteCode xác định một lời mời và các thuộc tính của nó. |

Với các phụ thuộc nghiệp vụ đã nêu, những thuộc tính không khóa ở mỗi quan hệ phụ thuộc đầy đủ vào khóa; không có phụ thuộc bắc cầu giữa các thuộc tính không khóa. Do đó, 19 quan hệ đạt 3NF. Các quan hệ chỉ chứa khóa không có phụ thuộc hàm không tầm thường. Các phụ thuộc còn lại có vế trái là khóa chính hoặc một giá trị `ProfileID` khác NULL, được unique trong `User`, nên theo các giả định này các quan hệ cũng đạt BCNF.

## Điều chỉnh để bản SQL khớp ERD và giữ chuẩn hóa

- Ảnh relational model mới được giữ nguyên. `ProfileID` là FK ở `User`, trỏ tới PK `UserProfile.ProfileID`; `UserProfile` không chứa `UserID`. SQL dùng đúng cấu trúc này. `ProfileID` trong User nullable để user có thể chưa có hồ sơ, và unique khi có giá trị để không dùng chung một hồ sơ.
- `ConnectedAccounts` lưu nhiều tài khoản cho một User, nên PK phải gồm (`UserID`, `Platform`, `ExternalUserName`). Chỉ dùng UserID làm PK sẽ không lưu được nhiều tài khoản cho cùng user.
- `ParentCategorySVID` và `ParentCategoryCNNO` trong ảnh được triển khai bằng `ServerID` hiện có cùng `ParentNo`; như vậy vẫn tạo FK ghép tới Category trong cùng server mà không lặp ServerID.
- Khóa cha của Message được hiển thị đủ ba thành phần trong ảnh. Vì quy tắc yêu cầu reply cùng channel, SQL lưu `ParentMessageNo`; `ServerID` và `ChannelNo` hiện tại hoàn tất FK ghép tự tham chiếu. Lưu lại bản sao của hai cột khóa sẽ tạo phụ thuộc bộ phận và không cần thiết.
- Bỏ các UNIQUE cho (`UserName`, `Email`), (`ServerName`, `CreatedAt`) và (`ServerID`, `ChannelName`, `CreatedAt`) vì ảnh không đánh dấu các tổ hợp đó là khóa.

`project.sql`, `insert_data.sql` và `queries.sql` dùng đúng 19 tên quan hệ ở trên. Trigger chỉ áp dụng các ràng buộc nghiệp vụ và subtype; trigger không tạo thêm bảng.
