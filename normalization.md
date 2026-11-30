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
| `HoldsRole` | (`ServerID`, `UserID`, `RoleNo`) | Không có thuộc tính ngoài khóa | Mỗi dòng gắn một role của server cho một user; trigger yêu cầu user có trong `Joins` của cùng server. |
| `CustomEmoji` | (`ServerID`, `EmojiNo`) | `EmojiName`, `ImagePath`, `CreatedAt` | EmojiNo có phạm vi trong server. |
| `Channel` | (`ServerID`, `ChannelNo`) | `ChannelName`, `CreatedAt`, `DisplayPosition`, `Kind`, `ParentNo` | ChannelNo có phạm vi trong server; ParentNo là FK tùy chọn tới category cùng server; category không có cha. |
| `CategoryChannel` | (`ServerID`, `ChannelNo`) | Không có thuộc tính ngoài khóa | Khóa kế thừa từ Channel; đánh dấu loại Category. |
| `MessageChannel` | (`ServerID`, `ChannelNo`) | Không có thuộc tính ngoài khóa | Khóa kế thừa từ Channel; cha chung cho Text và Announcement. |
| `TextChannel` | (`ServerID`, `ChannelNo`) | `SlowModeSeconds` | Thuộc tính phụ thuộc vào khóa subtype của channel. |
| `AnnouncementChannel` | (`ServerID`, `ChannelNo`) | `AllowFollow` | Thuộc tính phụ thuộc vào khóa subtype của channel. |
| `VoiceChannel` | (`ServerID`, `ChannelNo`) | `UserLimit`, `Bitrate` | Thuộc tính phụ thuộc vào khóa subtype của channel. |
| `Message` | (`ServerID`, `ChannelNo`, `MessageNo`) | `SenderID`, `Body`, `SentAt`, `IsEdited`, `ParentMessageNo` | MessageNo có phạm vi trong channel; FK ghép trỏ trực tiếp tới `Channel`, FK `SenderID` trỏ tới `User`; trigger yêu cầu người gửi có trong `Joins` của server và parent cùng channel phải được gửi trước. |
| `Attachment` | (`ServerID`, `ChannelNo`, `MessageNo`, `FileNo`) | `FileName`, `StoragePath`, `FileType` | FileNo có phạm vi trong message. |
| `ReactionType` | `Code` | Không có thuộc tính ngoài khóa | Danh mục các loại reaction. |
| `ReactsWith` | (`ServerID`, `ChannelNo`, `MessageNo`, `UserID`, `Code`) | `ReactedAt` | FK ba cột trỏ tới đúng `Message`; `UserID` trỏ tới `User`, trigger yêu cầu người thả reaction thuộc server của message. |
| `Invitation` | `InviteCode` | `ServerID`, `UserID`, `CreatedAt`, `ExpiresAt`, `MaxUses` | Có FK riêng tới `Server` và `User`; trigger yêu cầu người tạo có trong `Joins` của server đó. |

## Chứng minh 2NF, 3NF và BCNF

### Phụ thuộc hàm và khóa ứng viên

Xét từng quan hệ `R` trong bảng trên. Gọi `K` là tập thuộc tính ở cột PK. Phép chứng minh dùng giả định nghiệp vụ sau cho mỗi quan hệ: tập phụ thuộc hàm trên toàn bộ quan hệ được sinh bởi các phụ thuộc `K → A`, với từng thuộc tính `A` ngoài `K` đã liệt kê. Chẳng hạn, trong `Joins`, cặp `(ServerID, UserID)` xác định từng giá trị `Nickname`, `JoinedAt` và `MemberStatus`. Một khóa ngoại như `Joins.UserID` bảo đảm user tồn tại ở bảng `User`. Trong `Joins`, cùng user vẫn có thể có nickname khác nhau ở các server.

Riêng với `User`, chỉ mục `UX_User_ProfileID` cho phép suy ra `ProfileID → UserID` **trên tập dòng có hồ sơ**. Nhiều user có thể chưa có hồ sơ (`ProfileID IS NULL`), nên không thể dùng `ProfileID` làm khóa ứng viên của toàn bảng. Phép chứng minh bên dưới chỉ dùng các phụ thuộc hàm vô điều kiện của mô hình logic.

Ký hiệu `X⁺` là bao đóng của tập thuộc tính `X`, tức tập các thuộc tính suy ra được từ `X`. Với các phụ thuộc trên, có hai trường hợp:

- Nếu `X` chứa đầy đủ `K`, từ `K` suy ra được mọi thuộc tính ngoài khóa. Khi đó `X⁺` gồm toàn bộ thuộc tính của `R`, nên `X` là siêu khóa.
- Nếu `X` thiếu bất kỳ thành phần nào của `K`, không áp dụng được phụ thuộc nào để bổ sung thuộc tính. Khi đó `X⁺ = X`, kể cả khi `X` đã chứa một số thuộc tính ngoài khóa.

Vậy mọi siêu khóa đều chứa `K`, và bỏ bất kỳ thuộc tính nào khỏi `K` đều làm mất tính siêu khóa. **Khóa ứng viên duy nhất của mỗi quan hệ, theo tập phụ thuộc đang xét, chính là PK ghi ở dòng tương ứng.**

### Chứng minh 2NF

Một quan hệ đạt 2NF khi đạt 1NF và mỗi thuộc tính ngoài mọi khóa ứng viên phụ thuộc đầy đủ vào từng khóa ứng viên. Các quan hệ đã thỏa 1NF như phần đầu trình bày. Có thể kiểm tra điều kiện phụ thuộc đầy đủ cho cả 19 quan hệ theo ba nhóm:

- **4 quan hệ có khóa đơn và có thuộc tính ngoài khóa** gồm `User`, `UserProfile`, `Server` và `Invitation`. Tập con thực sự duy nhất của mỗi khóa là tập rỗng. Theo các phụ thuộc đã nêu, tập rỗng không xác định thuộc tính mô tả nào.
- **10 quan hệ có khóa ghép và có thuộc tính ngoài khóa** gồm `Joins`, `Role`, `CustomEmoji`, `Channel`, `TextChannel`, `AnnouncementChannel`, `VoiceChannel`, `Message`, `Attachment` và `ReactsWith`. Với mọi tập con thực sự `S` của khóa ghép, `S⁺ = S`, nên `S` không xác định được thuộc tính ngoài khóa. Ví dụ, trong `Attachment`, bộ `(ServerID, ChannelNo, MessageNo)` xác định tin nhắn, nhưng một tin có thể có nhiều tệp khác tên. Thêm `FileNo` mới đủ để xác định `FileName` của tệp đó.
- **5 quan hệ chỉ gồm thuộc tính khóa** là `ConnectedAccounts`, `HoldsRole`, `CategoryChannel`, `MessageChannel` và `ReactionType`. Điều kiện 2NF được thỏa vì các quan hệ này không có thuộc tính ngoài khóa để phát sinh phụ thuộc bộ phận.

### Chứng minh 3NF

Với mỗi phụ thuộc hàm không tầm thường `X → A` (tức `A` nằm ngoài `X`), 3NF yêu cầu ít nhất một trong hai điều kiện: `X` là siêu khóa, hoặc `A` thuộc một khóa ứng viên. Nếu `X → A` đúng thì `X⁺` phải chứa thêm `A`. Theo kết quả bao đóng, điều này chỉ xảy ra khi `X` chứa đủ `K`. Do đó mọi phụ thuộc đang xét đều thỏa điều kiện thứ nhất của 3NF. Ví dụ, trong `Invitation`, `InviteCode → ServerID` thỏa điều kiện vì `InviteCode` là khóa. Nhiều lời mời của cùng server có thể có thời hạn khác nhau, nên không suy ra `ServerID → ExpiresAt`.

### Chứng minh BCNF

BCNF yêu cầu vế trái của **mọi** phụ thuộc hàm không tầm thường đều là siêu khóa. Giả sử có một phụ thuộc `X → A` vi phạm BCNF. Vì `X` không phải siêu khóa, `X` thiếu ít nhất một thành phần của `K`, nên `X⁺ = X`. Nhưng `X → A` không tầm thường lại đòi hỏi `X⁺` chứa thêm `A` ngoài `X`. Hai kết quả mâu thuẫn. Lập luận này bao phủ cả các phụ thuộc suy diễn từ tập ban đầu.

**Kết luận.** Cả 19 quan hệ đạt 2NF, 3NF và BCNF theo tập phụ thuộc hàm toàn quan hệ đã nêu. Nếu quy tắc nghiệp vụ bổ sung một phụ thuộc hàm mới, cần tính lại khóa ứng viên và kiểm tra vế trái của phụ thuộc đó ở quan hệ liên quan.

## Điều chỉnh để bản SQL khớp ERD và giữ chuẩn hóa

- **User và hồ sơ.** Trong [sơ đồ Chen](Chen_ERD.drawio.png), một user có thể có 0 hoặc 1 hồ sơ. Đường đôi từ `UserProfile` đến `Has profile` yêu cầu mỗi hồ sơ thuộc đúng 1 user. Theo [mô hình quan hệ](Relational_Model.png), SQL đặt FK `User.ProfileID` trỏ tới `UserProfile.ProfileID`. Giá trị `NULL` cho phép user chưa có hồ sơ. Chỉ mục duy nhất `UX_User_ProfileID` áp dụng khi `ProfileID IS NOT NULL`, nên hai user không thể dùng chung một hồ sơ. SQL vẫn cho phép một dòng `UserProfile` chưa được user nào tham chiếu. Vì vậy yêu cầu mỗi hồ sơ phải có chủ trong sơ đồ Chen chưa được DDL bảo đảm.
- **Tài khoản ngoài.** Ảnh mô hình quan hệ chỉ gạch dưới `UserID` ở `ConnectedAccounts`. SQL hiệu chỉnh thành PK `(UserID, Platform, ExternalUserName)` vì mỗi dòng biểu diễn một liên kết giữa user và tài khoản trên một nền tảng. Ví dụ, một user có thể liên kết hai tài khoản GitHub tên `an-hoc` và `an-lam`. Hai dòng này hợp lệ vì khác `ExternalUserName`. Khóa ghép chặn việc thêm lại cùng một liên kết.
- FK ghép `Channel(ServerID, ParentNo) → CategoryChannel(ServerID, ChannelNo)` biểu diễn hai cột `ParentCategorySVID` và `ParentCategoryCNNO` trong ảnh. Channel không phải category có thể nằm dưới một category cùng server; category luôn có `ParentNo = NULL`. Ràng buộc `CK_Channel_CategoryHasNoParent` giữ category ở gốc. Ràng buộc `CHECK` riêng chặn channel tự làm cha. Vì vậy trigger `ChannelIntegrity` chỉ cần lo subtype, loại channel cố định và giữ channel cho server.
- **Tin trả lời.** Ảnh ghi khóa của tin cha là `(ParentServerID, ParentChannelNo, ParentMessageNo)`. Vì tin trả lời và tin cha phải cùng kênh, SQL dùng lại `ServerID` và `ChannelNo` của tin trả lời trong FK `Message(ServerID, ChannelNo, ParentMessageNo) → Message(ServerID, ChannelNo, MessageNo)`. Cách này tránh lưu lặp mã server và mã kênh. Trong dữ liệu mẫu, tin `(10, 4, 4)` có `ParentMessageNo = 2`, nên trỏ tới tin `(10, 4, 2)`. Tin gốc có `ParentMessageNo = NULL`. Trigger yêu cầu tin cha có `SentAt` sớm hơn tin trả lời và không cho đổi `ParentMessageNo` hoặc `SentAt` sau khi tạo, nên quan hệ reply luôn đi về quá khứ và không tạo vòng lặp.
- **Tư cách thành viên.** Các FK bám theo đường nối trong ERD: `HoldsRole` trỏ tới `Role` ghép và `User`; `Message` trỏ tới `Channel` ghép và `User`; `ReactsWith` trỏ tới `Message` bằng ba cột và `User`; `Invitation` trỏ riêng tới `Server` và `User`. Trigger kiểm tra người giữ role, người gửi, người thả reaction và người tạo invitation có trong `Joins` của server tương ứng khi thêm hoặc sửa các dòng đó. Khi thành viên rời server, trigger xóa các dòng `HoldsRole` tương ứng; tin nhắn, reaction và invitation cũ vẫn được giữ.
- **Tính duy nhất.** Các quy tắc nghiệp vụ hiện tại cho phép trùng các tổ hợp `User(UserName, Email)`, `Server(ServerName, CreatedAt)` và `Channel(ServerID, ChannelName, CreatedAt)`. Vì vậy, `project.sql` không khai báo `UNIQUE` cho ba tổ hợp này. Ví dụ, hai server khác `ServerID` vẫn có thể trùng tên và thời điểm tạo.

`project.sql`, `insert_data.sql` và `queries.sql` dùng đúng 19 tên quan hệ ở trên. Trigger chỉ áp dụng các ràng buộc nghiệp vụ và subtype; trigger không tạo thêm bảng.
