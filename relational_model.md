# Relational model Discord

Tài liệu này đối chiếu 19 quan hệ trong mô hình hiện tại với cách triển khai trên SQL Server. [Mô hình quan hệ hiện tại](Relational_Model.png) · [Lược đồ SQL](project.sql)

Bản SVG lưu thiết kế cũ, trong đó FK hồ sơ nằm ở `UserProfile.UserID`. SQL hiện tại đặt FK ở `User.ProfileID`; chỉ category được làm cha, còn category luôn ở gốc. [Sơ đồ phiên bản cũ](Relational_Schema.svg)

Tên bảng trong ảnh được dùng làm tên SQL: `User`, `Server`, `Role`, `Message`, `Joins`, `HoldsRole`, `ConnectedAccounts` và `ReactsWith`. `Joins`, `HoldsRole` và `ConnectedAccounts` thuộc relational model: hai bảng đầu biểu diễn các quan hệ M:N; bảng cuối lưu thuộc tính đa trị của User.

## 19 quan hệ, khóa và thuộc tính

| Quan hệ | PK | Thuộc tính khác |
|---|---|---|
| `User` | `UserID` | `UserName`, `Email`, `PasswordHash`, `CreatedAt`, `AccountStatus`, `ProfileID` (FK nullable, unique khi khác NULL) |
| `UserProfile` | `ProfileID` | `Bio`, `AvatarURL` |
| `ConnectedAccounts` | (`UserID`, `Platform`, `ExternalUserName`) | — |
| `Server` | `ServerID` | `ServerName`, `CreatedAt`, `Description`, `OwnerID` (FK) |
| `Joins` | (`ServerID`, `UserID`) | `Nickname`, `JoinedAt`, `MemberStatus` |
| `Role` | (`ServerID`, `RoleNo`) | `RoleName`, `Color`, `PermissionDescription` |
| `HoldsRole` | (`ServerID`, `UserID`, `RoleNo`) | — |
| `CustomEmoji` | (`ServerID`, `EmojiNo`) | `EmojiName`, `ImagePath`, `CreatedAt` |
| `Channel` | (`ServerID`, `ChannelNo`) | `ChannelName`, `CreatedAt`, `DisplayPosition`, `Kind`, `ParentNo` (nullable FK) |
| `CategoryChannel` | (`ServerID`, `ChannelNo`) | — |
| `MessageChannel` | (`ServerID`, `ChannelNo`) | — |
| `TextChannel` | (`ServerID`, `ChannelNo`) | `SlowModeSeconds` |
| `AnnouncementChannel` | (`ServerID`, `ChannelNo`) | `AllowFollow` |
| `VoiceChannel` | (`ServerID`, `ChannelNo`) | `UserLimit`, `Bitrate` |
| `Message` | (`ServerID`, `ChannelNo`, `MessageNo`) | `SenderID`, `Body`, `SentAt`, `IsEdited`, `ParentMessageNo` (nullable) |
| `Attachment` | (`ServerID`, `ChannelNo`, `MessageNo`, `FileNo`) | `FileName`, `StoragePath`, `FileType` |
| `ReactionType` | `Code` | — |
| `ReactsWith` | (`ServerID`, `ChannelNo`, `MessageNo`, `UserID`, `Code`) | `ReactedAt` |
| `Invitation` | `InviteCode` | `ServerID`, `UserID`, `CreatedAt`, `ExpiresAt`, `MaxUses` |

## Khóa ngoại

| Bảng nguồn | Cột FK | Bảng đích | Cột đích |
|---|---|---|---|
| `User` | `ProfileID` | `UserProfile` | `ProfileID` |
| `ConnectedAccounts` | `UserID` | `User` | `UserID` |
| `Server` | `OwnerID` | `User` | `UserID` |
| `Joins` | `ServerID` | `Server` | `ServerID` |
| `Joins` | `UserID` | `User` | `UserID` |
| `Role` | `ServerID` | `Server` | `ServerID` |
| `HoldsRole` | `UserID` | `User` | `UserID` |
| `HoldsRole` | (`ServerID`, `RoleNo`) | `Role` | (`ServerID`, `RoleNo`) |
| `CustomEmoji` | `ServerID` | `Server` | `ServerID` |
| `Channel` | `ServerID` | `Server` | `ServerID` |
| `Channel` | (`ServerID`, `ParentNo`) | `CategoryChannel` | (`ServerID`, `ChannelNo`) |
| `CategoryChannel` | (`ServerID`, `ChannelNo`) | `Channel` | (`ServerID`, `ChannelNo`) |
| `MessageChannel` | (`ServerID`, `ChannelNo`) | `Channel` | (`ServerID`, `ChannelNo`) |
| `TextChannel` | (`ServerID`, `ChannelNo`) | `MessageChannel` | (`ServerID`, `ChannelNo`) |
| `AnnouncementChannel` | (`ServerID`, `ChannelNo`) | `MessageChannel` | (`ServerID`, `ChannelNo`) |
| `VoiceChannel` | (`ServerID`, `ChannelNo`) | `Channel` | (`ServerID`, `ChannelNo`) |
| `Message` | (`ServerID`, `ChannelNo`) | `Channel` | (`ServerID`, `ChannelNo`) |
| `Message` | `SenderID` | `User` | `UserID` |
| `Message` | (`ServerID`, `ChannelNo`, `ParentMessageNo`) | `Message` | (`ServerID`, `ChannelNo`, `MessageNo`) |
| `Attachment` | (`ServerID`, `ChannelNo`, `MessageNo`) | `Message` | (`ServerID`, `ChannelNo`, `MessageNo`) |
| `ReactsWith` | `Code` | `ReactionType` | `Code` |
| `ReactsWith` | (`ServerID`, `ChannelNo`, `MessageNo`) | `Message` | (`ServerID`, `ChannelNo`, `MessageNo`) |
| `ReactsWith` | `UserID` | `User` | `UserID` |
| `Invitation` | `ServerID` | `Server` | `ServerID` |
| `Invitation` | `UserID` | `User` | `UserID` |

## Ghi chú ánh xạ và các điểm đã hiệu chỉnh

- `Joins` là quan hệ M:N giữa User và Server, đồng thời lưu các thuộc tính của quan hệ. SQL không thêm bảng membership khác.
- `HoldsRole` có FK ghép (`ServerID`, `RoleNo`) tới `Role` và FK `UserID` tới `User`, đúng theo các đường nối trong mô hình. Trigger kiểm tra cặp server-user có trong `Joins` trước khi thêm hoặc sửa phân công role.
- Khi một dòng thành viên bị xóa khỏi `Joins`, trigger xóa các phân công role tương ứng khỏi `HoldsRole`. Tin nhắn, reaction và invitation đã tạo được giữ như dữ liệu lịch sử; tư cách thành viên được kiểm tra khi thêm hoặc sửa các dòng đó.
- Ở `ConnectedAccounts`, ảnh chỉ gạch dưới `UserID`. SQL dùng PK `(UserID, Platform, ExternalUserName)` để một user có thể liên kết nhiều tài khoản trên cùng nền tảng. Mỗi bộ ba xuất hiện tối đa một lần.
- SQL đặt FK `User.ProfileID` theo ảnh mô hình quan hệ. Cột này cho phép `NULL` và có chỉ mục duy nhất trên các giá trị khác `NULL`. Do đó, mỗi user có tối đa một hồ sơ và mỗi hồ sơ được tối đa một user tham chiếu. Sơ đồ Chen yêu cầu mỗi hồ sơ thuộc đúng một user, còn DDL cho phép tạo hồ sơ trước khi gắn với user. `Role` không có `ProfileID`.
- `ParentCategorySVID` và `ParentCategoryCNNO` trong ảnh được triển khai bằng `ServerID` hiện có cùng `ParentNo`; như vậy vẫn tạo FK ghép tới Category trong cùng server mà không lặp ServerID. Category luôn có `ParentNo = NULL`; chỉ channel không phải category mới được gắn vào category.
- Ảnh ghi khóa cha của Message bằng server, channel và message number. Vì quy tắc yêu cầu reply ở cùng channel, SQL lưu `ParentMessageNo`; `ServerID` và `ChannelNo` hiện tại hoàn tất FK ghép tự tham chiếu, tránh lặp các thành phần khóa.
- Tin trả lời phải trỏ đến tin có `SentAt` sớm hơn. Sau khi tạo tin, `ParentMessageNo` và `SentAt` không được đổi; nội dung tin và trạng thái chỉnh sửa vẫn có thể cập nhật.
- `Message` trỏ trực tiếp tới `Channel` bằng FK ghép (`ServerID`, `ChannelNo`), còn `SenderID` trỏ trực tiếp tới `User`. Trigger kiểm tra channel thuộc loại Text hoặc Announcement và người gửi có trong `Joins` của server đó.
- `ReactsWith` trỏ tới đúng message bằng đủ ba cột (`ServerID`, `ChannelNo`, `MessageNo`), đồng thời `UserID` trỏ trực tiếp tới `User`; trigger kiểm tra người thả reaction thuộc `Joins` của server chứa message.
- `Invitation` có hai FK riêng: `ServerID` tới `Server` và `UserID` tới `User`. Trigger kiểm tra người tạo là thành viên của server đó. Như vậy sơ đồ giữ đúng các đường nối trực tiếp mà không dùng `Joins` làm bảng đích của FK.
- `MessageChannel` có sẵn trong ảnh và làm quan hệ cha chung cho Text và Announcement. Phần FK từ Message đi trực tiếp tới `Channel`; trigger duy trì quy tắc chỉ hai loại kênh này nhận tin nhắn.
- Các tổ hợp tên và thông tin tài khoản, server hoặc kênh chỉ cần ràng buộc duy nhất khi có quy tắc nghiệp vụ tương ứng. Ba tổ hợp đã đối chiếu với DDL được liệt kê trong [phần điều chỉnh của báo cáo chuẩn hóa](normalization.md#điều-chỉnh-để-bản-sql-khớp-erd-và-giữ-chuẩn-hóa).

Các ràng buộc SQL bảo đảm chủ sở hữu, người giữ role, người gửi tin, người tạo lời mời và người thả reaction thuộc server tương ứng. Các quan hệ FK đi theo ERD; trigger kiểm tra quy tắc nghiệp vụ về tư cách thành viên. Chỉ Category channel làm cha; chỉ Text/Announcement channel chứa tin nhắn.
