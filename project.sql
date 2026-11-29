-- Part 1 | Discord Community Database | SQL Server 2016+
-- Chạy toàn bộ file trên một kết nối SSMS. Dùng CSDL mới tên DiscordPart1.
EXEC sys.sp_set_session_context @key=N'DiscordLabNew', @value=NULL;
IF DB_ID(N'DiscordPart1') IS NOT NULL
    THROW 51000, N'CSDL DiscordPart1 đã tồn tại. Hãy dùng một tên CSDL mới.', 1;
EXEC(N'CREATE DATABASE DiscordPart1');
EXEC sys.sp_set_session_context @key=N'DiscordLabNew', @value=1;
GO
USE DiscordPart1;
GO
-- SSMS vẫn gửi batch sau khi batch trước lỗi. Chỉ khởi tạo khi kết nối vừa
-- tạo CSDL trong chính lần chạy này (dấu phiên được đặt ở batch đầu).
-- Khởi tạo chạy tuần tự, không dùng transaction. Nếu lỗi giữa chừng, xóa DiscordPart1 rồi chạy lại.
IF ISNULL(TRY_CONVERT(int,SESSION_CONTEXT(N'DiscordLabNew')),0) <> 1 OR DB_NAME() <> N'DiscordPart1'
    THROW 51000, N'Dừng khởi tạo vì phiên này chưa tạo đúng CSDL mới.', 1;
EXEC sys.sp_set_session_context @key=N'DiscordLabNew', @value=NULL;
IF EXISTS (SELECT 1 FROM sys.configurations WHERE name=N'nested triggers' AND value_in_use=0)
    THROW 51000, N'Bài thực hành dùng cấu hình nested triggers = 1 của SQL Server.', 1;

CREATE TABLE dbo.AppUser (
    UserID int PRIMARY KEY,
    UserName nvarchar(80) NOT NULL,
    Email nvarchar(254) NOT NULL,
    PasswordHash varchar(512) NOT NULL,
    CreatedAt datetime2(7) NOT NULL DEFAULT SYSDATETIME(),
    AccountStatus nvarchar(30) NOT NULL,
    CONSTRAINT UQ_AppUser_Identity UNIQUE (UserName, Email)
);
CREATE TABLE dbo.UserProfile (
    ProfileID int PRIMARY KEY,
    UserID int NOT NULL REFERENCES dbo.AppUser(UserID),
    Bio nvarchar(1000) NULL,
    AvatarURL nvarchar(2048) NULL,
    UNIQUE (UserID)
);
CREATE TABLE dbo.UserConnection (
    UserID int NOT NULL REFERENCES dbo.AppUser(UserID),
    Platform nvarchar(60) NOT NULL,
    ExternalUserName nvarchar(100) NOT NULL,
    PRIMARY KEY (UserID, Platform, ExternalUserName)
);
CREATE TABLE dbo.DiscordServer (
    ServerID int PRIMARY KEY,
    ServerName nvarchar(100) NOT NULL,
    CreatedAt datetime2(7) NOT NULL DEFAULT SYSDATETIME(),
    Description nvarchar(1000) NULL,
    OwnerID int NOT NULL REFERENCES dbo.AppUser(UserID),
    UNIQUE (ServerName, CreatedAt)
);
CREATE TABLE dbo.ServerMember (
    ServerID int NOT NULL REFERENCES dbo.DiscordServer(ServerID),
    UserID int NOT NULL REFERENCES dbo.AppUser(UserID),
    Nickname nvarchar(100) NOT NULL,
    JoinedAt datetime2(7) NOT NULL DEFAULT SYSDATETIME(),
    MemberStatus nvarchar(30) NOT NULL,
    PRIMARY KEY (ServerID, UserID)
);
CREATE TABLE dbo.ServerRole (
    ServerID int NOT NULL REFERENCES dbo.DiscordServer(ServerID),
    RoleNo int NOT NULL,
    RoleName nvarchar(100) NOT NULL,
    Color char(7) NOT NULL,
    PermissionDescription nvarchar(1000) NULL,
    PRIMARY KEY (ServerID, RoleNo)
);
CREATE TABLE dbo.MemberRole (
    ServerID int NOT NULL, UserID int NOT NULL, RoleNo int NOT NULL,
    PRIMARY KEY (ServerID, UserID, RoleNo),
    FOREIGN KEY (ServerID, UserID) REFERENCES dbo.ServerMember(ServerID, UserID),
    FOREIGN KEY (ServerID, RoleNo) REFERENCES dbo.ServerRole(ServerID, RoleNo)
);
-- Số thứ tự của kênh là cục bộ trong server. C, T, V, A lần lượt là
-- danh mục, văn bản, thoại, thông báo.
CREATE TABLE dbo.Channel (
    ServerID int NOT NULL REFERENCES dbo.DiscordServer(ServerID),
    ChannelNo int NOT NULL,
    ChannelName nvarchar(100) NOT NULL,
    CreatedAt datetime2(7) NOT NULL DEFAULT SYSDATETIME(),
    DisplayPosition int NOT NULL CHECK (DisplayPosition >= 0),
    Kind char(1) NOT NULL CHECK (Kind IN ('C','T','V','A')),
    ParentNo int NULL,
    PRIMARY KEY (ServerID, ChannelNo),
    UNIQUE (ServerID, ChannelName, CreatedAt),
    CHECK (ParentNo IS NULL OR ParentNo <> ChannelNo),
    CONSTRAINT CK_Channel_CategoryHasNoParent CHECK (Kind <> 'C' OR ParentNo IS NULL)
);
CREATE TABLE dbo.CategoryChannel (
    ServerID int NOT NULL, ChannelNo int NOT NULL,
    PRIMARY KEY (ServerID, ChannelNo),
    FOREIGN KEY (ServerID, ChannelNo)
        REFERENCES dbo.Channel(ServerID, ChannelNo) ON DELETE CASCADE
);
CREATE TABLE dbo.MessageChannel (
    ServerID int NOT NULL, ChannelNo int NOT NULL,
    PRIMARY KEY (ServerID, ChannelNo),
    FOREIGN KEY (ServerID, ChannelNo)
        REFERENCES dbo.Channel(ServerID, ChannelNo) ON DELETE CASCADE
);
CREATE TABLE dbo.TextChannel (
    ServerID int NOT NULL, ChannelNo int NOT NULL,
    SlowModeSeconds int NOT NULL DEFAULT 0 CHECK (SlowModeSeconds >= 0),
    PRIMARY KEY (ServerID, ChannelNo),
    FOREIGN KEY (ServerID, ChannelNo)
        REFERENCES dbo.MessageChannel(ServerID, ChannelNo) ON DELETE CASCADE
);
CREATE TABLE dbo.VoiceChannel (
    ServerID int NOT NULL, ChannelNo int NOT NULL,
    UserLimit int NOT NULL DEFAULT 0 CHECK (UserLimit >= 0),
    Bitrate int NOT NULL DEFAULT 64000 CHECK (Bitrate > 0),
    PRIMARY KEY (ServerID, ChannelNo),
    FOREIGN KEY (ServerID, ChannelNo)
        REFERENCES dbo.Channel(ServerID, ChannelNo) ON DELETE CASCADE
);
CREATE TABLE dbo.AnnouncementChannel (
    ServerID int NOT NULL, ChannelNo int NOT NULL,
    AllowFollow bit NOT NULL DEFAULT 0,
    PRIMARY KEY (ServerID, ChannelNo),
    FOREIGN KEY (ServerID, ChannelNo)
        REFERENCES dbo.MessageChannel(ServerID, ChannelNo) ON DELETE CASCADE
);
ALTER TABLE dbo.Channel ADD FOREIGN KEY (ServerID, ParentNo)
    REFERENCES dbo.CategoryChannel(ServerID, ChannelNo);

CREATE TABLE dbo.ChatMessage (
    ServerID int NOT NULL, ChannelNo int NOT NULL, MessageNo int NOT NULL,
    AuthorID int NOT NULL, Body nvarchar(max) NOT NULL,
    SentAt datetime2(7) NOT NULL DEFAULT SYSDATETIME(),
    IsEdited bit NOT NULL DEFAULT 0, ReplyToNo int NULL,
    PRIMARY KEY (ServerID, ChannelNo, MessageNo),
    FOREIGN KEY (ServerID, ChannelNo) REFERENCES dbo.MessageChannel(ServerID, ChannelNo),
    FOREIGN KEY (ServerID, AuthorID) REFERENCES dbo.ServerMember(ServerID, UserID),
    FOREIGN KEY (ServerID, ChannelNo, ReplyToNo)
        REFERENCES dbo.ChatMessage(ServerID, ChannelNo, MessageNo),
    CHECK (ReplyToNo IS NULL OR ReplyToNo <> MessageNo)
);
CREATE TABLE dbo.Attachment (
    ServerID int NOT NULL, ChannelNo int NOT NULL, MessageNo int NOT NULL, FileNo int NOT NULL,
    FileName nvarchar(255) NOT NULL, StoragePath nvarchar(2048) NOT NULL, FileType nvarchar(100) NOT NULL,
    PRIMARY KEY (ServerID, ChannelNo, MessageNo, FileNo),
    FOREIGN KEY (ServerID, ChannelNo, MessageNo) REFERENCES dbo.ChatMessage(ServerID, ChannelNo, MessageNo)
);
CREATE TABLE dbo.ReactionType (
    Code nvarchar(80) COLLATE Latin1_General_100_BIN2 NOT NULL PRIMARY KEY
);
CREATE TABLE dbo.Reaction (
    ServerID int NOT NULL, ChannelNo int NOT NULL, MessageNo int NOT NULL, UserID int NOT NULL,
    Code nvarchar(80) COLLATE Latin1_General_100_BIN2 NOT NULL REFERENCES dbo.ReactionType(Code),
    ReactedAt datetime2(7) NOT NULL DEFAULT SYSDATETIME(),
    PRIMARY KEY (ServerID, ChannelNo, MessageNo, UserID, Code),
    FOREIGN KEY (ServerID, ChannelNo, MessageNo) REFERENCES dbo.ChatMessage(ServerID, ChannelNo, MessageNo),
    FOREIGN KEY (ServerID, UserID) REFERENCES dbo.ServerMember(ServerID, UserID)
);
CREATE TABLE dbo.Invitation (
    InviteCode varchar(64) PRIMARY KEY,
    ServerID int NOT NULL, CreatorID int NOT NULL,
    CreatedAt datetime2(7) NOT NULL DEFAULT SYSDATETIME(),
    ExpiresAt datetime2(7) NOT NULL, MaxUses int NOT NULL CHECK (MaxUses > 0),
    CHECK (ExpiresAt > CreatedAt),
    FOREIGN KEY (ServerID, CreatorID) REFERENCES dbo.ServerMember(ServerID, UserID)
);
CREATE TABLE dbo.CustomEmoji (
    ServerID int NOT NULL REFERENCES dbo.DiscordServer(ServerID), EmojiNo int NOT NULL,
    EmojiName nvarchar(80) NOT NULL, ImagePath nvarchar(2048) NOT NULL,
    CreatedAt datetime2(7) NOT NULL DEFAULT SYSDATETIME(),
    PRIMARY KEY (ServerID, EmojiNo)
);

-- EXEC tạo trigger trong batch riêng vì CREATE TRIGGER phải đứng đầu batch.
EXEC(N'CREATE TRIGGER dbo.ChannelIntegrity ON dbo.Channel AFTER INSERT, UPDATE, DELETE AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM inserted) AND NOT EXISTS (SELECT 1 FROM deleted) RETURN;
    IF EXISTS (SELECT 1 FROM inserted i JOIN deleted d
               ON i.ServerID=d.ServerID AND i.ChannelNo=d.ChannelNo WHERE i.Kind<>d.Kind)
        THROW 51007, N''Loại của một kênh đã tạo là cố định.'', 1;
    INSERT dbo.CategoryChannel (ServerID, ChannelNo)
        SELECT i.ServerID, i.ChannelNo FROM inserted i WHERE i.Kind = ''C''
        AND NOT EXISTS (SELECT 1 FROM dbo.CategoryChannel s WHERE s.ServerID=i.ServerID AND s.ChannelNo=i.ChannelNo);
    INSERT dbo.MessageChannel (ServerID, ChannelNo)
        SELECT i.ServerID, i.ChannelNo FROM inserted i WHERE i.Kind IN (''T'',''A'')
        AND NOT EXISTS (SELECT 1 FROM dbo.MessageChannel s WHERE s.ServerID=i.ServerID AND s.ChannelNo=i.ChannelNo);
    INSERT dbo.TextChannel (ServerID, ChannelNo)
        SELECT i.ServerID, i.ChannelNo FROM inserted i WHERE i.Kind = ''T''
        AND NOT EXISTS (SELECT 1 FROM dbo.TextChannel s WHERE s.ServerID=i.ServerID AND s.ChannelNo=i.ChannelNo);
    INSERT dbo.VoiceChannel (ServerID, ChannelNo)
        SELECT i.ServerID, i.ChannelNo FROM inserted i WHERE i.Kind = ''V''
        AND NOT EXISTS (SELECT 1 FROM dbo.VoiceChannel s WHERE s.ServerID=i.ServerID AND s.ChannelNo=i.ChannelNo);
    INSERT dbo.AnnouncementChannel (ServerID, ChannelNo)
        SELECT i.ServerID, i.ChannelNo FROM inserted i WHERE i.Kind = ''A''
        AND NOT EXISTS (SELECT 1 FROM dbo.AnnouncementChannel s WHERE s.ServerID=i.ServerID AND s.ChannelNo=i.ChannelNo);

    IF EXISTS (
        SELECT 1 FROM deleted d WHERE NOT EXISTS (
            SELECT 1 FROM dbo.Channel c WITH (UPDLOCK,HOLDLOCK) WHERE c.ServerID=d.ServerID
        )
    ) THROW 51001, N''Cộng đồng phải có ít nhất một kênh.'', 1;

    IF EXISTS (SELECT 1 FROM inserted WHERE ParentNo IS NOT NULL)
    BEGIN
        DECLARE @cycle bit = 0;
        ;WITH Walk AS (
            SELECT ServerID, ParentNo, CAST(CONCAT(''/'',ChannelNo,''/'') AS varchar(max)) AS Seen, 0 AS Cyclic
            FROM inserted WHERE ParentNo IS NOT NULL
            UNION ALL
            SELECT w.ServerID, c.ParentNo, CAST(CONCAT(w.Seen,c.ChannelNo,''/'') AS varchar(max)),
                   CASE WHEN CHARINDEX(CONCAT(''/'',c.ChannelNo,''/''),w.Seen)>0 THEN 1 ELSE 0 END
            FROM Walk w JOIN dbo.Channel c WITH (UPDLOCK,HOLDLOCK)
                ON c.ServerID=w.ServerID AND c.ChannelNo=w.ParentNo
            WHERE w.Cyclic=0
        )
        SELECT TOP (1) @cycle=1 FROM Walk WHERE Cyclic=1 OPTION (MAXRECURSION 0);
        IF @cycle=1 THROW 51002, N''Cây danh mục có chu trình.'', 1;
    END;
END');

-- Bảo vệ quan hệ ISA toàn phần, loại trừ nhau khi sửa trực tiếp bảng con.
EXEC(N'CREATE TRIGGER dbo.ProtectCategoryChannel ON dbo.CategoryChannel AFTER INSERT, UPDATE, DELETE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted i JOIN dbo.Channel c WITH (UPDLOCK,HOLDLOCK)
               ON c.ServerID=i.ServerID AND c.ChannelNo=i.ChannelNo WHERE c.Kind<>''C'')
        THROW 51008, N''Sai loại kênh cha.'', 1;
    IF EXISTS (SELECT 1 FROM deleted d JOIN dbo.Channel c WITH (UPDLOCK,HOLDLOCK)
               ON c.ServerID=d.ServerID AND c.ChannelNo=d.ChannelNo
               WHERE NOT EXISTS (SELECT 1 FROM dbo.CategoryChannel s
                   WHERE s.ServerID=d.ServerID AND s.ChannelNo=d.ChannelNo))
        THROW 51003, N''Kênh cha phải có một dòng chuyên biệt.'', 1;
END');
EXEC(N'CREATE TRIGGER dbo.ProtectMessageChannel ON dbo.MessageChannel AFTER INSERT, UPDATE, DELETE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted i JOIN dbo.Channel c WITH (UPDLOCK,HOLDLOCK)
               ON c.ServerID=i.ServerID AND c.ChannelNo=i.ChannelNo WHERE c.Kind NOT IN (''T'',''A''))
        THROW 51008, N''MessageChannel chỉ gồm text và announcement channel.'', 1;
    IF EXISTS (SELECT 1 FROM deleted d JOIN dbo.Channel c WITH (UPDLOCK,HOLDLOCK)
               ON c.ServerID=d.ServerID AND c.ChannelNo=d.ChannelNo
               WHERE NOT EXISTS (SELECT 1 FROM dbo.MessageChannel s
                   WHERE s.ServerID=d.ServerID AND s.ChannelNo=d.ChannelNo))
        THROW 51003, N''Kênh có tin nhắn phải còn trong MessageChannel.'', 1;
END');

EXEC(N'CREATE TRIGGER dbo.ProtectTextChannel ON dbo.TextChannel AFTER INSERT, UPDATE, DELETE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted i JOIN dbo.Channel c WITH (UPDLOCK,HOLDLOCK)
               ON c.ServerID=i.ServerID AND c.ChannelNo=i.ChannelNo WHERE c.Kind<>''T'')
        THROW 51008, N''Sai loại kênh cha.'', 1;
    IF EXISTS (SELECT 1 FROM deleted d JOIN dbo.Channel c WITH (UPDLOCK,HOLDLOCK)
               ON c.ServerID=d.ServerID AND c.ChannelNo=d.ChannelNo
               WHERE NOT EXISTS (SELECT 1 FROM dbo.TextChannel s
                   WHERE s.ServerID=d.ServerID AND s.ChannelNo=d.ChannelNo))
        THROW 51003, N''Kênh cha phải có một dòng chuyên biệt.'', 1;
END');
EXEC(N'CREATE TRIGGER dbo.ProtectVoiceChannel ON dbo.VoiceChannel AFTER INSERT, UPDATE, DELETE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted i JOIN dbo.Channel c WITH (UPDLOCK,HOLDLOCK)
               ON c.ServerID=i.ServerID AND c.ChannelNo=i.ChannelNo WHERE c.Kind<>''V'')
        THROW 51008, N''Sai loại kênh cha.'', 1;
    IF EXISTS (SELECT 1 FROM deleted d JOIN dbo.Channel c WITH (UPDLOCK,HOLDLOCK)
               ON c.ServerID=d.ServerID AND c.ChannelNo=d.ChannelNo
               WHERE NOT EXISTS (SELECT 1 FROM dbo.VoiceChannel s
                   WHERE s.ServerID=d.ServerID AND s.ChannelNo=d.ChannelNo))
        THROW 51003, N''Kênh cha phải có một dòng chuyên biệt.'', 1;
END');
EXEC(N'CREATE TRIGGER dbo.ProtectAnnouncementChannel ON dbo.AnnouncementChannel AFTER INSERT, UPDATE, DELETE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted i JOIN dbo.Channel c WITH (UPDLOCK,HOLDLOCK)
               ON c.ServerID=i.ServerID AND c.ChannelNo=i.ChannelNo WHERE c.Kind<>''A'')
        THROW 51008, N''Sai loại kênh cha.'', 1;
    IF EXISTS (SELECT 1 FROM deleted d JOIN dbo.Channel c WITH (UPDLOCK,HOLDLOCK)
               ON c.ServerID=d.ServerID AND c.ChannelNo=d.ChannelNo
               WHERE NOT EXISTS (SELECT 1 FROM dbo.AnnouncementChannel s
                   WHERE s.ServerID=d.ServerID AND s.ChannelNo=d.ChannelNo))
        THROW 51003, N''Kênh cha phải có một dòng chuyên biệt.'', 1;
END');

EXEC(N'CREATE TRIGGER dbo.ServerDefaults ON dbo.DiscordServer AFTER INSERT, UPDATE AS
BEGIN
    SET NOCOUNT ON;
    INSERT dbo.ServerMember (ServerID,UserID,Nickname,JoinedAt,MemberStatus)
        SELECT i.ServerID,i.OwnerID,u.UserName,
               CASE WHEN d.ServerID IS NULL THEN i.CreatedAt ELSE SYSDATETIME() END,N''Active''
        FROM inserted i JOIN dbo.AppUser u ON i.OwnerID=u.UserID
        LEFT JOIN deleted d ON d.ServerID=i.ServerID
        WHERE NOT EXISTS (SELECT 1 FROM dbo.ServerMember m WITH (UPDLOCK,HOLDLOCK)
                          WHERE m.ServerID=i.ServerID AND m.UserID=i.OwnerID);
    INSERT dbo.Channel (ServerID,ChannelNo,ChannelName,CreatedAt,DisplayPosition,Kind)
        SELECT i.ServerID,1,N''chung'',i.CreatedAt,0,''T'' FROM inserted i
        WHERE NOT EXISTS (SELECT 1 FROM deleted d WHERE d.ServerID=i.ServerID);
END');
EXEC(N'CREATE TRIGGER dbo.KeepOwnerMember ON dbo.ServerMember AFTER DELETE, UPDATE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (
        SELECT 1 FROM deleted d JOIN dbo.DiscordServer c WITH (UPDLOCK,HOLDLOCK)
            ON c.ServerID=d.ServerID AND c.OwnerID=d.UserID
        WHERE NOT EXISTS (SELECT 1 FROM dbo.ServerMember m WITH (UPDLOCK,HOLDLOCK)
                          WHERE m.ServerID=d.ServerID AND m.UserID=d.UserID)
    ) THROW 51004, N''Chủ sở hữu phải là thành viên của server.'', 1;
END');

EXEC(N'CREATE TRIGGER dbo.MessageIntegrity ON dbo.ChatMessage AFTER INSERT, UPDATE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (
        SELECT 1 FROM inserted i JOIN dbo.Channel c ON c.ServerID=i.ServerID AND c.ChannelNo=i.ChannelNo
        WHERE c.Kind NOT IN (''T'',''A'')
    ) THROW 51005, N''Chỉ kênh văn bản và kênh thông báo nhận tin nhắn.'', 1;
    IF NOT EXISTS (SELECT 1 FROM inserted WHERE ReplyToNo IS NOT NULL) RETURN;
    DECLARE @cycle bit = 0;
    ;WITH Walk AS (
        SELECT ServerID, ChannelNo, ReplyToNo,
               CAST(CONCAT(''/'',MessageNo,''/'') AS varchar(max)) AS Seen, 0 AS Cyclic
        FROM inserted WHERE ReplyToNo IS NOT NULL
        UNION ALL
        SELECT w.ServerID, w.ChannelNo, m.ReplyToNo, CAST(CONCAT(w.Seen,m.MessageNo,''/'') AS varchar(max)),
               CASE WHEN CHARINDEX(CONCAT(''/'',m.MessageNo,''/''),w.Seen)>0 THEN 1 ELSE 0 END
        FROM Walk w JOIN dbo.ChatMessage m WITH (UPDLOCK,HOLDLOCK)
          ON m.ServerID=w.ServerID AND m.ChannelNo=w.ChannelNo AND m.MessageNo=w.ReplyToNo
        WHERE w.Cyclic=0
    )
    SELECT TOP (1) @cycle=1 FROM Walk WHERE Cyclic=1 OPTION (MAXRECURSION 0);
    IF @cycle=1 THROW 51006, N''Chuỗi trả lời có chu trình.'', 1;
END');
