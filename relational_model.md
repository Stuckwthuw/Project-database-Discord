# Mô hình quan hệ Discord

Các sơ đồ nguồn editable là [Chen_ERD.drawio](Chen_ERD.drawio) và [Relational_Model.drawio](Relational_Model.drawio). Tệp [Relational_Schema.svg](Relational_Schema.svg) là bản xem nhanh. PK là khóa chính; AK là khóa ứng viên khác được khai báo bằng `UNIQUE`; FK là khóa ngoại. Tên bảng dưới đây khớp với `project.sql`.

## Các quan hệ

| Quan hệ | PK | AK | Thuộc tính khác |
|---|---|---|---|
| `AppUser` | `UserID` | (`UserName`, `Email`) | `UserName`, `Email`, `PasswordHash`, `CreatedAt`, `AccountStatus` |
| `UserProfile` | `ProfileID` | `UserID` | `Bio`, `AvatarURL` |
| `UserConnection` | (`UserID`, `Platform`, `ExternalUserName`) | — | — |
| `DiscordServer` | `ServerID` | (`ServerName`, `CreatedAt`) | `ServerName`, `CreatedAt`, `Description`, `OwnerID` |
| `ServerMember` | (`ServerID`, `UserID`) | — | `Nickname`, `JoinedAt`, `MemberStatus` |
| `ServerRole` | (`ServerID`, `RoleNo`) | — | `RoleName`, `Color`, `PermissionDescription` |
| `MemberRole` | (`ServerID`, `UserID`, `RoleNo`) | — | — |
| `Channel` | (`ServerID`, `ChannelNo`) | (`ServerID`, `ChannelName`, `CreatedAt`) | `ChannelName`, `CreatedAt`, `DisplayPosition`, `Kind`, `ParentNo` |
| `CategoryChannel` | (`ServerID`, `ChannelNo`) | — | — |
| `MessageChannel` | (`ServerID`, `ChannelNo`) | — | — |
| `TextChannel` | (`ServerID`, `ChannelNo`) | — | `SlowModeSeconds` |
| `VoiceChannel` | (`ServerID`, `ChannelNo`) | — | `UserLimit`, `Bitrate` |
| `AnnouncementChannel` | (`ServerID`, `ChannelNo`) | — | `AllowFollow` |
| `ChatMessage` | (`ServerID`, `ChannelNo`, `MessageNo`) | — | `AuthorID`, `Body`, `SentAt`, `IsEdited`, `ReplyToNo` |
| `Attachment` | (`ServerID`, `ChannelNo`, `MessageNo`, `FileNo`) | — | `FileName`, `StoragePath`, `FileType` |
| `ReactionType` | `Code` | — | — |
| `Reaction` | (`ServerID`, `ChannelNo`, `MessageNo`, `UserID`, `Code`) | — | `ReactedAt` |
| `Invitation` | `InviteCode` | — | `ServerID`, `CreatorID`, `CreatedAt`, `ExpiresAt`, `MaxUses` |
| `CustomEmoji` | (`ServerID`, `EmojiNo`) | — | `EmojiName`, `ImagePath`, `CreatedAt` |

## Ánh xạ ERD sang bảng

- **Thực thể yếu:** `ServerRole` của `Server` dùng PK (`ServerID`, `RoleNo`); `CustomEmoji` dùng (`ServerID`, `EmojiNo`); `Channel` dùng (`ServerID`, `ChannelNo`); `ChatMessage` dùng khóa channel cộng `MessageNo`; `Attachment` dùng khóa message cộng `FileNo`. Mã cục bộ là khóa bộ phận trong ERD; khi vào relational model, nó nằm trong PK ghép với khóa của chủ sở hữu.
- **Hồ sơ 1:1 tùy chọn:** `UserProfile.UserID` là FK `NOT NULL UNIQUE` tới `AppUser`. Mỗi profile thuộc đúng một user; user có thể chưa có profile.
- **1:N:** `OwnerID` ở `DiscordServer`; `ServerID` ở các bảng con `ServerRole`, `CustomEmoji`, `Channel`; khóa channel được lưu trong `ChatMessage`. `ChatMessage` trỏ tới `MessageChannel` để chỉ Text/Announcement channel nhận message.
- **M:N:** `Joins` thành `ServerMember` với PK (`ServerID`, `UserID`) và các thuộc tính `Nickname`, `JoinedAt`, `MemberStatus`. `Holds role` thành `MemberRole` với PK gồm cả `ServerID`, `UserID`, `RoleNo`; hai FK ghép lần lượt kiểm tra thành viên trong đúng server và role thuộc đúng server.
- **Thuộc tính đa trị phức hợp:** các tài khoản ngoài của một user thành các dòng trong `UserConnection`, với PK (`UserID`, `Platform`, `ExternalUserName`).
- **Quan hệ bậc ba:** `Reacts with` thành `Reaction`. PK gồm toàn bộ ba bên tham gia: khóa message (`ServerID`, `ChannelNo`, `MessageNo`), `UserID`, `Code`. Ba cột của message tạo một FK ghép duy nhất tới `ChatMessage`; `UserID` tham chiếu tư cách thành viên trong server; `Code` tham chiếu `ReactionType`.
- **Đệ quy Groups:** `Channel.ParentNo` nullable cùng `ServerID` tạo FK ghép (`ServerID`, `ParentNo`) tới `CategoryChannel(ServerID, ChannelNo)`. FK ghép bảo đảm cùng server và chỉ category làm cha. `CHECK` buộc category có `ParentNo = NULL`; channel thường có thể chưa thuộc category nào.
- **Đệ quy Replies to:** trong ERD, khóa của message cha là (`ParentServerID`, `ParentChannelNo`, `ParentMessageNo`) và trỏ về toàn bộ PK của `ChatMessage`. Vì project quy định reply ở cùng channel, SQL dùng dạng gọn tương đương: `ReplyToNo` cùng `ServerID`, `ChannelNo` hiện tại tạo FK (`ServerID`, `ChannelNo`, `ReplyToNo`) tới `ChatMessage(ServerID, ChannelNo, MessageNo)`. `ReplyToNo = NULL` nghĩa là message không phải reply.
- **ISA channel:** `Channel` có bốn loại rời nhau: Category, Text, Voice, Announcement. `MessageChannel` là supertype trung gian của Text và Announcement; `CategoryChannel`, `VoiceChannel`, `MessageChannel` kế thừa PK/FK (`ServerID`, `ChannelNo`) từ `Channel`; `TextChannel` và `AnnouncementChannel` kế thừa cùng khóa từ `MessageChannel`. Trigger tạo loại con đúng với `Kind` và ngăn ghi sai loại.

## Danh mục khóa ngoại

| Bảng nguồn | Cột FK | Bảng đích | Cột được tham chiếu |
|---|---|---|---|
| `UserProfile` | `UserID` | `AppUser` | `UserID` |
| `UserConnection` | `UserID` | `AppUser` | `UserID` |
| `DiscordServer` | `OwnerID` | `AppUser` | `UserID` |
| `ServerMember` | `ServerID` | `DiscordServer` | `ServerID` |
| `ServerMember` | `UserID` | `AppUser` | `UserID` |
| `ServerRole` | `ServerID` | `DiscordServer` | `ServerID` |
| `MemberRole` | (`ServerID`, `UserID`) | `ServerMember` | (`ServerID`, `UserID`) |
| `MemberRole` | (`ServerID`, `RoleNo`) | `ServerRole` | (`ServerID`, `RoleNo`) |
| `Channel` | `ServerID` | `DiscordServer` | `ServerID` |
| `Channel` | (`ServerID`, `ParentNo`) | `CategoryChannel` | (`ServerID`, `ChannelNo`) |
| `CategoryChannel` | (`ServerID`, `ChannelNo`) | `Channel` | (`ServerID`, `ChannelNo`) |
| `MessageChannel` | (`ServerID`, `ChannelNo`) | `Channel` | (`ServerID`, `ChannelNo`) |
| `TextChannel` | (`ServerID`, `ChannelNo`) | `MessageChannel` | (`ServerID`, `ChannelNo`) |
| `AnnouncementChannel` | (`ServerID`, `ChannelNo`) | `MessageChannel` | (`ServerID`, `ChannelNo`) |
| `VoiceChannel` | (`ServerID`, `ChannelNo`) | `Channel` | (`ServerID`, `ChannelNo`) |
| `ChatMessage` | (`ServerID`, `ChannelNo`) | `MessageChannel` | (`ServerID`, `ChannelNo`) |
| `ChatMessage` | (`ServerID`, `AuthorID`) | `ServerMember` | (`ServerID`, `UserID`) |
| `ChatMessage` | (`ServerID`, `ChannelNo`, `ReplyToNo`) | `ChatMessage` | (`ServerID`, `ChannelNo`, `MessageNo`) |
| `Attachment` | (`ServerID`, `ChannelNo`, `MessageNo`) | `ChatMessage` | (`ServerID`, `ChannelNo`, `MessageNo`) |
| `Reaction` | `Code` | `ReactionType` | `Code` |
| `Reaction` | (`ServerID`, `ChannelNo`, `MessageNo`) | `ChatMessage` | (`ServerID`, `ChannelNo`, `MessageNo`) |
| `Reaction` | (`ServerID`, `UserID`) | `ServerMember` | (`ServerID`, `UserID`) |
| `Invitation` | (`ServerID`, `CreatorID`) | `ServerMember` | (`ServerID`, `UserID`) |
| `CustomEmoji` | `ServerID` | `DiscordServer` | `ServerID` |

## Các ràng buộc nghiệp vụ được kiểm tra trong SQL

- `Channel.ParentNo` tham chiếu `CategoryChannel`, vì thế chỉ category có thể làm cha và cha cùng server. `CK_Channel_CategoryHasNoParent` buộc category không có cha. Trigger `ChannelIntegrity` ngăn chu trình trong cấu trúc nhóm.
- `ChatMessage` chỉ tham chiếu `MessageChannel`; bảng này chỉ chứa Text/Announcement channel. FK và trigger cùng ngăn Category/Voice nhận message.
- `ServerMember`, `MemberRole`, `ChatMessage`, `Reaction` và `Invitation` dùng FK ghép để bảo đảm người gửi, người phản ứng, người tạo lời mời và người giữ role thuộc đúng server.
- `ServerDefaults` tự thêm owner vào `ServerMember`; `KeepOwnerMember` bảo đảm owner vẫn là thành viên.
- Trigger ngăn chu trình trong chuỗi reply.

