# Mô hình quan hệ của Discord

Nguồn là [sơ đồ Chen của nhóm](Chen_ERD.drawio.png). Sơ đồ quan hệ có [bản xem bằng trình duyệt](Relational_Schema.svg). Mỗi dòng dưới đây là một quan hệ. PK là khóa chính, AK là khóa ứng viên khác được khai báo bằng UNIQUE. Cột cuối liệt kê các thuộc tính ngoài PK, kể cả cột có vai trò FK.

| Quan hệ | PK | AK | Các cột khác |
|---|---|---|---|
| `AppUser` | UserID | UserName, Email | UserName, Email, PasswordHash, CreatedAt, AccountStatus |
| `UserProfile` | ProfileID | UserID | UserID, Bio, AvatarURL |
| `UserConnection` | UserID, Platform, ExternalUserName | — | — |
| `DiscordServer` | ServerID | ServerName, CreatedAt | ServerName, CreatedAt, Description, OwnerID |
| `ServerMember` | ServerID, UserID | — | Nickname, JoinedAt, MemberStatus |
| `ServerRole` | ServerID, RoleNo | — | RoleName, Color, PermissionDescription |
| `MemberRole` | ServerID, UserID, RoleNo | — | — |
| `Channel` | ServerID, ChannelNo | ServerID, ChannelName, CreatedAt | ChannelName, CreatedAt, DisplayPosition, Kind, ParentNo |
| `CategoryChannel` | ServerID, ChannelNo | — | — |
| `TextChannel` | ServerID, ChannelNo | — | SlowModeSeconds |
| `VoiceChannel` | ServerID, ChannelNo | — | UserLimit, Bitrate |
| `AnnouncementChannel` | ServerID, ChannelNo | — | AllowFollow |
| `ChatMessage` | ServerID, ChannelNo, MessageNo | — | AuthorID, Body, SentAt, IsEdited, ReplyToNo |
| `Attachment` | ServerID, ChannelNo, MessageNo, FileNo | — | FileName, StoragePath, FileType |
| `ReactionType` | Code | — | — |
| `Reaction` | ServerID, ChannelNo, MessageNo, UserID, Code | — | ReactedAt |
| `Invitation` | InviteCode | — | ServerID, CreatorID, CreatedAt, ExpiresAt, MaxUses |
| `CustomEmoji` | ServerID, EmojiNo | — | EmojiName, ImagePath, CreatedAt |

## Từ hình Chen đến bảng

1. **Thực thể mạnh.** `User` thành `AppUser`, `Server` thành `DiscordServer`, `Role` thành `ServerRole`, `Message` thành `ChatMessage`. Mã số cục bộ luôn đi cùng khóa của thực thể cha.
2. **Thực thể yếu.** `Attachment` lấy khóa tin nhắn `(ServerID, ChannelNo, MessageNo)` ghép với khóa bộ phận `FileNo`. Một tin có thể có nhiều tệp; tệp số 1 của hai tin là hai đối tượng khác nhau.
3. **Quan hệ 1:1 tùy chọn.** `Has profile` đặt `UserID NOT NULL UNIQUE` vào `UserProfile`. Mỗi hồ sơ thuộc đúng một người. Người dùng mới có thể chưa có hồ sơ.
4. **Quan hệ 1:N.** `Owns` đưa OwnerID vào DiscordServer; `Defines`, `Has emoji` và `Hosts` đưa ServerID sang bảng con. `Contains` lưu khóa kênh ở ChatMessage. `Sends` và `Creates` dùng FK ghép tới ServerMember để kiểm tra tư cách thành viên. `Targets` xác định server của lời mời qua cùng ServerID.
5. **Quan hệ M:N.** `Joins` thành ServerMember và mang theo Nickname, JoinedAt, MemberStatus. `Holds role` thành MemberRole. Cặp (ServerID, UserID) xác định thành viên, cặp (ServerID, RoleNo) xác định vai trò cùng server.
6. **Thuộc tính đa trị phức hợp.** Mỗi cặp (Platform, ExternalUserName) của một người tạo một dòng trong UserConnection.
7. **Quan hệ ba ngôi.** `Reacts with` thành Reaction. Một dòng ghi một người dùng, một tin và một loại cảm xúc, cùng thời điểm ReactedAt. FK thành viên kiểm soát phạm vi server. ReactionType.Code là loại dùng trong reaction; CustomEmoji là tài nguyên riêng của server như trên ERD.
8. **Đệ quy.** Groups dùng (ServerID, ParentNo) trỏ tới CategoryChannel. Replies to dùng (ServerID, ChannelNo, ReplyToNo) trỏ tới ChatMessage. Giá trị NULL biểu thị kênh hoặc tin gốc. Trigger ngăn chu trình trực tiếp và gián tiếp.
9. **ISA toàn phần và loại trừ.** Channel lưu thuộc tính chung cùng mã loại vật lý Kind. Bốn bảng con dùng PK cũng là FK đến Channel. C = Category, T = Text, V = Voice, A = Announcement. Kind chỉ lưu ở bảng cha. Trigger tạo đúng bảng con khi thêm kênh, kiểm tra loại khi ghi vào bảng con và bảo vệ dòng chuyên biệt khi kênh còn tồn tại.

## Danh mục khóa ngoại

| Bảng tham chiếu | Cột FK | Bảng đích | Cột được tham chiếu |
|---|---|---|---|
| UserProfile | UserID | AppUser | UserID |
| UserConnection | UserID | AppUser | UserID |
| DiscordServer | OwnerID | AppUser | UserID |
| ServerMember | ServerID | DiscordServer | ServerID |
| ServerMember | UserID | AppUser | UserID |
| ServerRole | ServerID | DiscordServer | ServerID |
| MemberRole | ServerID, UserID | ServerMember | ServerID, UserID |
| MemberRole | ServerID, RoleNo | ServerRole | ServerID, RoleNo |
| Channel | ServerID | DiscordServer | ServerID |
| CategoryChannel | ServerID, ChannelNo | Channel | ServerID, ChannelNo |
| TextChannel | ServerID, ChannelNo | Channel | ServerID, ChannelNo |
| VoiceChannel | ServerID, ChannelNo | Channel | ServerID, ChannelNo |
| AnnouncementChannel | ServerID, ChannelNo | Channel | ServerID, ChannelNo |
| ChatMessage | ServerID, ChannelNo | Channel | ServerID, ChannelNo |
| ChatMessage | ServerID, AuthorID | ServerMember | ServerID, UserID |
| ChatMessage | ServerID, ChannelNo, ReplyToNo | ChatMessage | ServerID, ChannelNo, MessageNo |
| Attachment | ServerID, ChannelNo, MessageNo | ChatMessage | ServerID, ChannelNo, MessageNo |
| Reaction | Code | ReactionType | Code |
| Reaction | ServerID, ChannelNo, MessageNo | ChatMessage | ServerID, ChannelNo, MessageNo |
| Reaction | ServerID, UserID | ServerMember | ServerID, UserID |
| Invitation | ServerID, CreatorID | ServerMember | ServerID, UserID |
| CustomEmoji | ServerID | DiscordServer | ServerID |
| Channel | ServerID, ParentNo | CategoryChannel | ServerID, ChannelNo |
