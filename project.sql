-- Part 1 | Discord Community Database | SQL Server 2016+
-- Chạy toàn bộ file trên một kết nối SSMS. Dùng CSDL mới tên DiscordPart1.
CREATE DATABASE DiscordPart1;
GO
USE DiscordPart1;
GO
-- Khởi tạo chạy tuần tự.  Nếu lỗi giữa chừng, xóa DiscordPart1 rồi chạy lại.

CREATE TABLE dbo.[User] (
    UserID int PRIMARY KEY,
    UserName nvarchar(80) NOT NULL,
    Email nvarchar(254) NOT NULL,
    PasswordHash varchar(512) NOT NULL,
    CreatedAt datetime2(7) NOT NULL DEFAULT SYSDATETIME(),
    AccountStatus nvarchar(30) NOT NULL,
    ProfileID int NULL
);
CREATE TABLE dbo.UserProfile (
    ProfileID int PRIMARY KEY,
    Bio nvarchar(1000) NULL,
    AvatarURL nvarchar(2048) NULL
);
ALTER TABLE dbo.[User] ADD CONSTRAINT FK_User_UserProfile
    FOREIGN KEY (ProfileID) REFERENCES dbo.UserProfile(ProfileID);
CREATE UNIQUE INDEX UX_User_ProfileID ON dbo.[User](ProfileID) WHERE ProfileID IS NOT NULL;
CREATE TABLE dbo.ConnectedAccounts (
    UserID int NOT NULL REFERENCES dbo.[User](UserID),
    Platform nvarchar(60) NOT NULL,
    ExternalUserName nvarchar(100) NOT NULL,
    PRIMARY KEY (UserID, Platform, ExternalUserName)
);
CREATE TABLE dbo.[Server] (
    ServerID int PRIMARY KEY,
    ServerName nvarchar(100) NOT NULL,
    CreatedAt datetime2(7) NOT NULL DEFAULT SYSDATETIME(),
    Description nvarchar(1000) NULL,
    OwnerID int NOT NULL REFERENCES dbo.[User](UserID)
);
CREATE TABLE dbo.Joins (
    ServerID int NOT NULL REFERENCES dbo.[Server](ServerID),
    UserID int NOT NULL REFERENCES dbo.[User](UserID),
    Nickname nvarchar(100) NOT NULL,
    JoinedAt datetime2(7) NOT NULL DEFAULT SYSDATETIME(),
    MemberStatus nvarchar(30) NOT NULL,
    PRIMARY KEY (ServerID, UserID)
);
CREATE TABLE dbo.[Role] (
    ServerID int NOT NULL REFERENCES dbo.[Server](ServerID),
    RoleNo int NOT NULL,
    RoleName nvarchar(100) NOT NULL,
    Color char(7) NOT NULL,
    PermissionDescription nvarchar(1000) NULL,
    PRIMARY KEY (ServerID, RoleNo)
);
CREATE TABLE dbo.HoldsRole (
    ServerID int NOT NULL, UserID int NOT NULL REFERENCES dbo.[User](UserID), RoleNo int NOT NULL,
    PRIMARY KEY (ServerID, UserID, RoleNo),
    FOREIGN KEY (ServerID, RoleNo) REFERENCES dbo.[Role](ServerID, RoleNo)
);
-- Số thứ tự của kênh là cục bộ trong server. C, T, V, A lần lượt là
-- danh mục, văn bản, thoại, thông báo. Category không có category cha.
CREATE TABLE dbo.Channel (
    ServerID int NOT NULL REFERENCES dbo.[Server](ServerID),
    ChannelNo int NOT NULL,
    ChannelName nvarchar(100) NOT NULL,
    CreatedAt datetime2(7) NOT NULL DEFAULT SYSDATETIME(),
    DisplayPosition int NOT NULL CHECK (DisplayPosition >= 0),
    Kind char(1) NOT NULL CHECK (Kind IN ('C','T','V','A')),
    ParentNo int NULL,
    PRIMARY KEY (ServerID, ChannelNo),
    CONSTRAINT CK_Channel_CategoryHasNoParent CHECK (Kind <> 'C' OR ParentNo IS NULL),
    CHECK (ParentNo IS NULL OR ParentNo <> ChannelNo)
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

CREATE TABLE dbo.[Message] (
    ServerID int NOT NULL, ChannelNo int NOT NULL, MessageNo int NOT NULL,
    SenderID int NOT NULL, Body nvarchar(max) NOT NULL,
    SentAt datetime2(7) NOT NULL DEFAULT SYSDATETIME(),
    IsEdited bit NOT NULL DEFAULT 0, ParentMessageNo int NULL,
    PRIMARY KEY (ServerID, ChannelNo, MessageNo),
    FOREIGN KEY (ServerID, ChannelNo) REFERENCES dbo.Channel(ServerID, ChannelNo),
    FOREIGN KEY (SenderID) REFERENCES dbo.[User](UserID),
    FOREIGN KEY (ServerID, ChannelNo, ParentMessageNo)
        REFERENCES dbo.[Message](ServerID, ChannelNo, MessageNo),
    CHECK (ParentMessageNo IS NULL OR ParentMessageNo <> MessageNo)
);
CREATE TABLE dbo.Attachment (
    ServerID int NOT NULL, ChannelNo int NOT NULL, MessageNo int NOT NULL, FileNo int NOT NULL,
    FileName nvarchar(255) NOT NULL, StoragePath nvarchar(2048) NOT NULL, FileType nvarchar(100) NOT NULL,
    PRIMARY KEY (ServerID, ChannelNo, MessageNo, FileNo),
    FOREIGN KEY (ServerID, ChannelNo, MessageNo) REFERENCES dbo.[Message](ServerID, ChannelNo, MessageNo)
);
CREATE TABLE dbo.ReactionType (
    Code nvarchar(80) COLLATE Latin1_General_100_BIN2 NOT NULL PRIMARY KEY
);
CREATE TABLE dbo.ReactsWith (
    ServerID int NOT NULL, ChannelNo int NOT NULL, MessageNo int NOT NULL,
    UserID int NOT NULL REFERENCES dbo.[User](UserID),
    Code nvarchar(80) COLLATE Latin1_General_100_BIN2 NOT NULL REFERENCES dbo.ReactionType(Code),
    ReactedAt datetime2(7) NOT NULL DEFAULT SYSDATETIME(),
    PRIMARY KEY (ServerID, ChannelNo, MessageNo, UserID, Code),
    FOREIGN KEY (ServerID, ChannelNo, MessageNo) REFERENCES dbo.[Message](ServerID, ChannelNo, MessageNo)
);
CREATE TABLE dbo.Invitation (
    InviteCode varchar(64) PRIMARY KEY,
    ServerID int NOT NULL REFERENCES dbo.[Server](ServerID),
    UserID int NOT NULL REFERENCES dbo.[User](UserID),
    CreatedAt datetime2(7) NOT NULL DEFAULT SYSDATETIME(),
    ExpiresAt datetime2(7) NOT NULL, MaxUses int NOT NULL CHECK (MaxUses > 0),
    CHECK (ExpiresAt > CreatedAt)
);
CREATE TABLE dbo.CustomEmoji (
    ServerID int NOT NULL REFERENCES dbo.[Server](ServerID), EmojiNo int NOT NULL,
    EmojiName nvarchar(80) NOT NULL, ImagePath nvarchar(2048) NOT NULL,
    CreatedAt datetime2(7) NOT NULL DEFAULT SYSDATETIME(),
    PRIMARY KEY (ServerID, EmojiNo)
);

-- Mỗi trigger nằm trong batch riêng vì CREATE TRIGGER phải đứng đầu batch.

GO
CREATE TRIGGER dbo.ChannelIntegrity ON dbo.Channel AFTER INSERT, UPDATE, DELETE AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM inserted) AND NOT EXISTS (SELECT 1 FROM deleted) RETURN;
    IF EXISTS (SELECT 1 FROM inserted i JOIN deleted d
               ON i.ServerID=d.ServerID AND i.ChannelNo=d.ChannelNo WHERE i.Kind<>d.Kind)
        THROW 51007, N'Loại của một kênh đã tạo là cố định.', 1;
    INSERT dbo.CategoryChannel (ServerID, ChannelNo)
        SELECT i.ServerID, i.ChannelNo FROM inserted i WHERE i.Kind = 'C'
        AND NOT EXISTS (SELECT 1 FROM dbo.CategoryChannel s WHERE s.ServerID=i.ServerID AND s.ChannelNo=i.ChannelNo);
    INSERT dbo.MessageChannel (ServerID, ChannelNo)
        SELECT i.ServerID, i.ChannelNo FROM inserted i WHERE i.Kind IN ('T','A')
        AND NOT EXISTS (SELECT 1 FROM dbo.MessageChannel s WHERE s.ServerID=i.ServerID AND s.ChannelNo=i.ChannelNo);
    INSERT dbo.TextChannel (ServerID, ChannelNo)
        SELECT i.ServerID, i.ChannelNo FROM inserted i WHERE i.Kind = 'T'
        AND NOT EXISTS (SELECT 1 FROM dbo.TextChannel s WHERE s.ServerID=i.ServerID AND s.ChannelNo=i.ChannelNo);
    INSERT dbo.VoiceChannel (ServerID, ChannelNo)
        SELECT i.ServerID, i.ChannelNo FROM inserted i WHERE i.Kind = 'V'
        AND NOT EXISTS (SELECT 1 FROM dbo.VoiceChannel s WHERE s.ServerID=i.ServerID AND s.ChannelNo=i.ChannelNo);
    INSERT dbo.AnnouncementChannel (ServerID, ChannelNo)
        SELECT i.ServerID, i.ChannelNo FROM inserted i WHERE i.Kind = 'A'
        AND NOT EXISTS (SELECT 1 FROM dbo.AnnouncementChannel s WHERE s.ServerID=i.ServerID AND s.ChannelNo=i.ChannelNo);

    IF EXISTS (
        SELECT 1 FROM deleted d WHERE NOT EXISTS (
            SELECT 1 FROM dbo.Channel c WITH (UPDLOCK,HOLDLOCK) WHERE c.ServerID=d.ServerID
        )
    ) THROW 51001, N'Cộng đồng phải có ít nhất một kênh.', 1;

END
GO


-- Bảo vệ quan hệ ISA toàn phần, loại trừ nhau khi sửa trực tiếp bảng con.

CREATE TRIGGER dbo.ProtectCategoryChannel ON dbo.CategoryChannel AFTER INSERT, UPDATE, DELETE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted i JOIN dbo.Channel c WITH (UPDLOCK,HOLDLOCK)
               ON c.ServerID=i.ServerID AND c.ChannelNo=i.ChannelNo WHERE c.Kind<>'C')
        THROW 51008, N'Sai loại kênh cha.', 1;
    IF EXISTS (SELECT 1 FROM deleted d JOIN dbo.Channel c WITH (UPDLOCK,HOLDLOCK)
               ON c.ServerID=d.ServerID AND c.ChannelNo=d.ChannelNo
               WHERE NOT EXISTS (SELECT 1 FROM dbo.CategoryChannel s
                   WHERE s.ServerID=d.ServerID AND s.ChannelNo=d.ChannelNo))
        THROW 51003, N'Kênh cha phải có một dòng chuyên biệt.', 1;
END
GO

CREATE TRIGGER dbo.ProtectMessageChannel ON dbo.MessageChannel AFTER INSERT, UPDATE, DELETE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted i JOIN dbo.Channel c WITH (UPDLOCK,HOLDLOCK)
               ON c.ServerID=i.ServerID AND c.ChannelNo=i.ChannelNo WHERE c.Kind NOT IN ('T','A'))
        THROW 51008, N'MessageChannel chỉ gồm text và announcement channel.', 1;
    IF EXISTS (SELECT 1 FROM deleted d JOIN dbo.Channel c WITH (UPDLOCK,HOLDLOCK)
               ON c.ServerID=d.ServerID AND c.ChannelNo=d.ChannelNo
               WHERE NOT EXISTS (SELECT 1 FROM dbo.MessageChannel s
                   WHERE s.ServerID=d.ServerID AND s.ChannelNo=d.ChannelNo))
        THROW 51003, N'Kênh có tin nhắn phải còn trong MessageChannel.', 1;
END
GO


CREATE TRIGGER dbo.ProtectTextChannel ON dbo.TextChannel AFTER INSERT, UPDATE, DELETE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted i JOIN dbo.Channel c WITH (UPDLOCK,HOLDLOCK)
               ON c.ServerID=i.ServerID AND c.ChannelNo=i.ChannelNo WHERE c.Kind<>'T')
        THROW 51008, N'Sai loại kênh cha.', 1;
    IF EXISTS (SELECT 1 FROM deleted d JOIN dbo.Channel c WITH (UPDLOCK,HOLDLOCK)
               ON c.ServerID=d.ServerID AND c.ChannelNo=d.ChannelNo
               WHERE NOT EXISTS (SELECT 1 FROM dbo.TextChannel s
                   WHERE s.ServerID=d.ServerID AND s.ChannelNo=d.ChannelNo))
        THROW 51003, N'Kênh cha phải có một dòng chuyên biệt.', 1;
END
GO

CREATE TRIGGER dbo.ProtectVoiceChannel ON dbo.VoiceChannel AFTER INSERT, UPDATE, DELETE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted i JOIN dbo.Channel c WITH (UPDLOCK,HOLDLOCK)
               ON c.ServerID=i.ServerID AND c.ChannelNo=i.ChannelNo WHERE c.Kind<>'V')
        THROW 51008, N'Sai loại kênh cha.', 1;
    IF EXISTS (SELECT 1 FROM deleted d JOIN dbo.Channel c WITH (UPDLOCK,HOLDLOCK)
               ON c.ServerID=d.ServerID AND c.ChannelNo=d.ChannelNo
               WHERE NOT EXISTS (SELECT 1 FROM dbo.VoiceChannel s
                   WHERE s.ServerID=d.ServerID AND s.ChannelNo=d.ChannelNo))
        THROW 51003, N'Kênh cha phải có một dòng chuyên biệt.', 1;
END
GO

CREATE TRIGGER dbo.ProtectAnnouncementChannel ON dbo.AnnouncementChannel AFTER INSERT, UPDATE, DELETE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted i JOIN dbo.Channel c WITH (UPDLOCK,HOLDLOCK)
               ON c.ServerID=i.ServerID AND c.ChannelNo=i.ChannelNo WHERE c.Kind<>'A')
        THROW 51008, N'Sai loại kênh cha.', 1;
    IF EXISTS (SELECT 1 FROM deleted d JOIN dbo.Channel c WITH (UPDLOCK,HOLDLOCK)
               ON c.ServerID=d.ServerID AND c.ChannelNo=d.ChannelNo
               WHERE NOT EXISTS (SELECT 1 FROM dbo.AnnouncementChannel s
                   WHERE s.ServerID=d.ServerID AND s.ChannelNo=d.ChannelNo))
        THROW 51003, N'Kênh cha phải có một dòng chuyên biệt.', 1;
END
GO

-- Các FK khớp ERD; trigger này kiểm tra điều kiện thành viên của Hold role.
CREATE TRIGGER dbo.HoldsRoleMembership ON dbo.HoldsRole AFTER INSERT, UPDATE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (
        SELECT 1 FROM inserted i
        WHERE NOT EXISTS (
            SELECT 1 FROM dbo.Joins j WITH (UPDLOCK,HOLDLOCK)
            WHERE j.ServerID=i.ServerID AND j.UserID=i.UserID
        )
    ) THROW 51012, N'Người giữ role phải là thành viên của server đó.', 1;
END
GO

CREATE TRIGGER dbo.ReactsWithMembership ON dbo.ReactsWith AFTER INSERT, UPDATE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (
        SELECT 1 FROM inserted i
        WHERE NOT EXISTS (
            SELECT 1 FROM dbo.Joins j WITH (UPDLOCK,HOLDLOCK)
            WHERE j.ServerID=i.ServerID AND j.UserID=i.UserID
        )
    ) THROW 51013, N'Người thả reaction phải là thành viên của server đó.', 1;
END
GO

CREATE TRIGGER dbo.InvitationMembership ON dbo.Invitation AFTER INSERT, UPDATE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (
        SELECT 1 FROM inserted i
        WHERE NOT EXISTS (
            SELECT 1 FROM dbo.Joins j WITH (UPDLOCK,HOLDLOCK)
            WHERE j.ServerID=i.ServerID AND j.UserID=i.UserID
        )
    ) THROW 51014, N'Người tạo invitation phải là thành viên của server đó.', 1;
END
GO


CREATE TRIGGER dbo.ServerDefaults ON dbo.[Server] AFTER INSERT, UPDATE AS
BEGIN
    SET NOCOUNT ON;
    INSERT dbo.Joins (ServerID,UserID,Nickname,JoinedAt,MemberStatus)
        SELECT i.ServerID,i.OwnerID,u.UserName,
               CASE WHEN d.ServerID IS NULL THEN i.CreatedAt ELSE SYSDATETIME() END,N'Active'
        FROM inserted i JOIN dbo.[User] u ON i.OwnerID=u.UserID
        LEFT JOIN deleted d ON d.ServerID=i.ServerID
        WHERE NOT EXISTS (SELECT 1 FROM dbo.Joins m WITH (UPDLOCK,HOLDLOCK)
                          WHERE m.ServerID=i.ServerID AND m.UserID=i.OwnerID);
    INSERT dbo.Channel (ServerID,ChannelNo,ChannelName,CreatedAt,DisplayPosition,Kind)
        SELECT i.ServerID,1,N'chung',i.CreatedAt,0,'T' FROM inserted i
        WHERE NOT EXISTS (SELECT 1 FROM deleted d WHERE d.ServerID=i.ServerID);
END
GO

CREATE TRIGGER dbo.JoinsMembershipIntegrity ON dbo.Joins AFTER DELETE, UPDATE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (
        SELECT 1 FROM deleted d JOIN dbo.[Server] c WITH (UPDLOCK,HOLDLOCK)
            ON c.ServerID=d.ServerID AND c.OwnerID=d.UserID
        WHERE NOT EXISTS (SELECT 1 FROM dbo.Joins m WITH (UPDLOCK,HOLDLOCK)
                          WHERE m.ServerID=d.ServerID AND m.UserID=d.UserID)
    ) THROW 51004, N'Chủ sở hữu phải là thành viên của server.', 1;

    DELETE FROM dbo.HoldsRole
    WHERE EXISTS (
        SELECT 1
        FROM deleted
        WHERE deleted.ServerID = dbo.HoldsRole.ServerID
          AND deleted.UserID = dbo.HoldsRole.UserID
    )
    AND NOT EXISTS (
        SELECT 1
        FROM dbo.Joins
        WHERE dbo.Joins.ServerID = dbo.HoldsRole.ServerID
          AND dbo.Joins.UserID = dbo.HoldsRole.UserID
    );
END
GO


-- Reply trỏ về tin cũ; khóa, thời điểm gửi và quan hệ reply cố định sau khi tạo.
CREATE TRIGGER dbo.MessageIntegrity ON dbo.[Message] AFTER INSERT, UPDATE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (
        SELECT 1 FROM inserted i
        JOIN dbo.Channel c ON c.ServerID=i.ServerID AND c.ChannelNo=i.ChannelNo
        WHERE c.Kind NOT IN ('T','A')
    ) THROW 51015, N'Chỉ text và announcement channel mới nhận tin nhắn.', 1;
    IF EXISTS (
        SELECT 1 FROM inserted i
        WHERE NOT EXISTS (
            SELECT 1 FROM dbo.Joins j WITH (UPDLOCK,HOLDLOCK)
            WHERE j.ServerID=i.ServerID AND j.UserID=i.SenderID
        )
    ) THROW 51016, N'Tác giả tin nhắn phải là thành viên của server đó.', 1;
    IF EXISTS (
        SELECT 1 FROM deleted d
        WHERE NOT EXISTS (
            SELECT 1 FROM inserted i
            WHERE i.ServerID=d.ServerID AND i.ChannelNo=d.ChannelNo AND i.MessageNo=d.MessageNo
        )
    ) THROW 51009, N'Không thể thay đổi khóa của tin nhắn.', 1;
    IF EXISTS (
        SELECT 1 FROM inserted i JOIN deleted d
          ON i.ServerID=d.ServerID AND i.ChannelNo=d.ChannelNo AND i.MessageNo=d.MessageNo
        WHERE (i.ParentMessageNo IS NULL AND d.ParentMessageNo IS NOT NULL)
           OR (i.ParentMessageNo IS NOT NULL AND d.ParentMessageNo IS NULL)
           OR i.ParentMessageNo<>d.ParentMessageNo
    ) THROW 51010, N'Không thể thay đổi tin nhắn được trả lời sau khi tạo.', 1;
    IF EXISTS (
        SELECT 1 FROM inserted i JOIN deleted d
          ON i.ServerID=d.ServerID AND i.ChannelNo=d.ChannelNo AND i.MessageNo=d.MessageNo
        WHERE i.SentAt<>d.SentAt
    ) THROW 51011, N'Không thể thay đổi thời điểm gửi sau khi tạo.', 1;
    IF EXISTS (
        SELECT 1
        FROM inserted reply
        JOIN dbo.[Message] parent
          ON parent.ServerID=reply.ServerID
         AND parent.ChannelNo=reply.ChannelNo
         AND parent.MessageNo=reply.ParentMessageNo
        WHERE reply.ParentMessageNo IS NOT NULL
          AND parent.SentAt>=reply.SentAt
    ) THROW 51006, N'Tin nhắn chỉ có thể trả lời tin được gửi trước đó.', 1;
END
GO
