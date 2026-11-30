# Relational model Discord

Relational model bạn gửi được giữ nguyên trong ảnh [Relational_Model.png](Relational_Model.png). Bản [Relational_Schema.svg](Relational_Schema.svg) từ trước được giữ nguyên. Tài liệu này ghi rõ cách triển khai 19 quan hệ đó trong SQL Server.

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
| `HoldsRole` | (`ServerID`, `UserID`) | `Joins` | (`ServerID`, `UserID`) |
| `HoldsRole` | (`ServerID`, `RoleNo`) | `Role` | (`ServerID`, `RoleNo`) |
| `CustomEmoji` | `ServerID` | `Server` | `ServerID` |
| `Channel` | `ServerID` | `Server` | `ServerID` |
| `Channel` | (`ServerID`, `ParentNo`) | `CategoryChannel` | (`ServerID`, `ChannelNo`) |
| `CategoryChannel` | (`ServerID`, `ChannelNo`) | `Channel` | (`ServerID`, `ChannelNo`) |
| `MessageChannel` | (`ServerID`, `ChannelNo`) | `Channel` | (`ServerID`, `ChannelNo`) |
| `TextChannel` | (`ServerID`, `ChannelNo`) | `MessageChannel` | (`ServerID`, `ChannelNo`) |
| `AnnouncementChannel` | (`ServerID`, `ChannelNo`) | `MessageChannel` | (`ServerID`, `ChannelNo`) |
| `VoiceChannel` | (`ServerID`, `ChannelNo`) | `Channel` | (`ServerID`, `ChannelNo`) |
| `Message` | (`ServerID`, `ChannelNo`) | `MessageChannel` | (`ServerID`, `ChannelNo`) |
| `Message` | (`ServerID`, `SenderID`) | `Joins` | (`ServerID`, `UserID`) |
| `Message` | (`ServerID`, `ChannelNo`, `ParentMessageNo`) | `Message` | (`ServerID`, `ChannelNo`, `MessageNo`) |
| `Attachment` | (`ServerID`, `ChannelNo`, `MessageNo`) | `Message` | (`ServerID`, `ChannelNo`, `MessageNo`) |
| `ReactsWith` | `Code` | `ReactionType` | `Code` |
| `ReactsWith` | (`ServerID`, `ChannelNo`, `MessageNo`) | `Message` | (`ServerID`, `ChannelNo`, `MessageNo`) |
| `ReactsWith` | (`ServerID`, `UserID`) | `Joins` | (`ServerID`, `UserID`) |
| `Invitation` | (`ServerID`, `UserID`) | `Joins` | (`ServerID`, `UserID`) |

## Ghi chú ánh xạ và các điểm đã hiệu chỉnh

- `Joins` là quan hệ M:N giữa User và Server, đồng thời lưu các thuộc tính của quan hệ. SQL không thêm bảng membership khác.
- `HoldsRole` là quan hệ giữa một lượt tham gia Server và một Role. Ba cột khóa cũng là FK qua hai khóa ngoại ghép ở bảng trên.
- `ConnectedAccounts` ánh xạ thuộc tính đa trị. Mỗi tài khoản ngoài là một dòng, nên khóa gồm (`UserID`, `Platform`, `ExternalUserName`). Nếu chỉ dùng `UserID` làm PK thì một user không thể lưu nhiều tài khoản.
- Ảnh mới đặt `ProfileID` ở `User` và không đặt `UserID` ở `UserProfile`; SQL làm đúng như vậy. `User.ProfileID` là FK nullable tới `UserProfile.ProfileID`, có unique index lọc giá trị khác NULL để user có thể chưa có profile nhưng không dùng chung một profile. `Role` không có `ProfileID`.
- `ParentCategorySVID` và `ParentCategoryCNNO` trong ảnh được triển khai bằng `ServerID` hiện có cùng `ParentNo`; như vậy vẫn tạo FK ghép tới Category trong cùng server mà không lặp ServerID.
- Ảnh ghi khóa cha của Message bằng server, channel và message number. Vì quy tắc yêu cầu reply ở cùng channel, SQL lưu `ParentMessageNo`; `ServerID` và `ChannelNo` hiện tại hoàn tất FK ghép tự tham chiếu, tránh lặp các thành phần khóa.
- `MessageChannel` có sẵn trong ảnh và làm quan hệ cha chung cho Text và Announcement.
- SQL dùng các khóa được đánh dấu trong relational model cùng khóa ghép cần thiết cho thuộc tính đa trị `ConnectedAccounts`. Không thêm UNIQUE cho username/email, server name/date hoặc channel name/date.

Các ràng buộc SQL bảo đảm chủ sở hữu, người gửi tin, người tạo lời mời và người thả reaction thuộc server tương ứng; chỉ Category channel làm cha; chỉ Text/Announcement channel chứa tin nhắn.
