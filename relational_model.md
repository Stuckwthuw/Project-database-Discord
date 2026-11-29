# Relational model Discord

Relational model bạn gửi được giữ nguyên trong ảnh [Relational_Model.png](Relational_Model.png). Bản [Relational_Schema.svg](Relational_Schema.svg) từ trước được giữ nguyên. Tài liệu này ghi rõ cách triển khai 19 quan hệ đó trong SQL Server.

Tên bảng trong ảnh được dùng làm tên SQL: `User`, `Server`, `Role`, `Message`, `Joins`, `HoldsRole`, `ConnectedAccounts` và `ReactsWith`. `Joins`, `HoldsRole` và `ConnectedAccounts` thuộc relational model: hai bảng đầu biểu diễn các quan hệ M:N; bảng cuối lưu thuộc tính đa trị của User.

## 19 quan hệ, khóa và thuộc tính

| Quan hệ | PK | Thuộc tính khác |
|---|---|---|
| `User` | `UserID` | `UserName`, `Email`, `PasswordHash`, `CreatedAt`, `AccountStatus` |
| `UserProfile` | `ProfileID` | `UserID` (FK, UNIQUE), `Bio`, `AvatarURL` |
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
| `UserProfile` | `UserID` | `User` | `UserID` |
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

## Mapping notes and corrections needed in the submitted image

- `Joins` is the M:N relationship between User and Server and stores its relationship attributes. The SQL does not add another membership table.
- `HoldsRole` is the relationship among a Server membership and a Role. Its three key columns are also foreign keys through the two composite references listed above.
- `ConnectedAccounts` maps the multi-valued external-account attribute. Each account is a separate row, so the key is (`UserID`, `Platform`, `ExternalUserName`). Underlining only `UserID`, as the image appears to do, would allow only one account row per user and would make the other account values non-identifying.
- The uploaded image shows `ProfileID` as an extra FK in `Role` and omits `UserID` from `UserProfile`. That does not match the Chen ERD's one-to-one `Has profile` relationship. SQL removes `Role.ProfileID` and puts `UserID` as a `UNIQUE` FK in `UserProfile`.
- The image shows `ParentCategorySVID` and `ParentCategoryCNNO`. In SQL, the existing `ServerID` plus nullable `ParentNo` form the same composite FK to a category in that server. Duplicating the parent server key would repeat the current row's `ServerID`.
- The image shows the parent message key as server, channel, and message number. Since the rule requires replies to stay in the same channel, SQL stores only nullable `ParentMessageNo`; current `ServerID` and `ChannelNo` complete the self-referencing FK. This keeps the rule while avoiding duplicate key columns.
- `MessageChannel` is already present in the image. It is the shared parent relation for Text and Announcement channels; it is not an extra relation added outside the model.
- PKs use only the identifiers marked as keys in the relational model (plus the required composite key for the multi-valued `ConnectedAccounts`). The SQL does not add candidate-key constraints for username/email, server name/date, or channel name/date.

SQL constraints also enforce that owners, message senders, invitation creators, and users adding reactions belong to the corresponding server; only Category channels can be parents; and only Text/Announcement channels can contain messages.
