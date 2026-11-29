-- Nạp bộ dữ liệu minh họa, chạy sau project.sql và chỉ chạy một lần.
-- Không dùng transaction tường minh. Nếu lỗi giữa chừng, xóa DiscordPart1,
-- rồi chạy lại project.sql và file này để nạp lại từ đầu.
USE DiscordPart1;
GO
IF DB_NAME() <> N'DiscordPart1' THROW 51101, N'Sai cơ sở dữ liệu.', 1;
BEGIN TRY
    IF EXISTS (SELECT 1 FROM dbo.[User] WHERE UserID BETWEEN 1 AND 6)
        THROW 51102, N'Mã người dùng mẫu đã tồn tại. Bộ dữ liệu chỉ cần nạp một lần.', 1;

    -- Các giá trị PasswordHash là dữ liệu giả dùng riêng cho bài CSDL.
    INSERT dbo.[User] (UserID,UserName,Email,PasswordHash,CreatedAt,AccountStatus) VALUES
      (1,N'an',N'an@example.test','demo-an','2026-11-01T08:00:00',N'Active'),
      (2,N'binh',N'binh@example.test','demo-binh','2026-11-01T08:05:00',N'Active'),
      (3,N'chi',N'chi@example.test','demo-chi','2026-11-02T10:00:00',N'Active'),
      (4,N'duy',N'duy@example.test','demo-duy','2026-11-03T10:00:00',N'Active'),
      (5,N'linh',N'linh@example.test','demo-linh','2026-11-04T10:00:00',N'Active'),
      (6,N'minh',N'minh@example.test','demo-minh','2026-11-05T10:00:00',N'Active');
    INSERT dbo.UserProfile (ProfileID,Bio,AvatarURL) VALUES
      (101,N'Học thiết kế cơ sở dữ liệu.',N'/avatars/an.png'),
      (102,N'Trợ giảng SQL.',NULL),(103,N'Quản lý CLB Game.',N'/avatars/chi.png');
    UPDATE dbo.[User] SET ProfileID=101 WHERE UserID=1;
    UPDATE dbo.[User] SET ProfileID=102 WHERE UserID=2;
    UPDATE dbo.[User] SET ProfileID=103 WHERE UserID=3;
    INSERT dbo.ConnectedAccounts (UserID,Platform,ExternalUserName) VALUES
      (1,N'GitHub',N'an-dev'),(1,N'Steam',N'an-play'),(2,N'GitHub',N'binh-sql'),
      (3,N'Twitch',N'chi-live'),(4,N'Steam',N'duy-game');

    -- Trigger tạo hai tư cách thành viên chủ sở hữu và kênh #chung số 1 ở mỗi server.
    INSERT dbo.[Server] (ServerID,ServerName,CreatedAt,Description,OwnerID) VALUES
      (10,N'Lớp CSDL','2026-11-10T08:00:00',N'Thảo luận bài tập SQL',1),
      (20,N'CLB Game','2026-11-10T09:00:00',N'Hẹn lịch chơi cùng nhau',3);
    INSERT dbo.Joins (ServerID,UserID,Nickname,JoinedAt,MemberStatus) VALUES
      (10,2,N'Bình SQL','2026-11-10T09:00:00',N'Active'),
      (10,3,N'Chi học SQL','2026-11-11T09:00:00',N'Active'),
      (10,5,N'Linh','2026-11-11T11:00:00',N'Active'),
      (20,2,N'Bình Gaming','2026-11-12T09:00:00',N'Active'),
      (20,4,N'Duy','2026-11-12T10:00:00',N'Active');
    INSERT dbo.[Role] (ServerID,RoleNo,RoleName,Color,PermissionDescription) VALUES
      (10,1,N'Trợ giảng','#198571',N'Hướng dẫn làm bài'),(10,2,N'Điều hành','#755AA1',N'Điều hành thảo luận'),
      (20,1,N'Đội trưởng','#395FA1',N'Tổ chức đội');
    INSERT dbo.HoldsRole (ServerID,UserID,RoleNo) VALUES
      (10,2,1),(10,2,2),(10,1,2),(20,4,1);

    INSERT dbo.Channel (ServerID,ChannelNo,ChannelName,CreatedAt,DisplayPosition,Kind,ParentNo) VALUES
      (10,2,N'HỌC TẬP','2026-11-10T08:01:00',1,'C',NULL),
      (10,7,N'thong-bao','2026-11-10T08:02:00',2,'A',NULL),
      (20,2,N'ĐẤU ĐỘI','2026-11-10T09:01:00',1,'C',NULL);
    INSERT dbo.Channel (ServerID,ChannelNo,ChannelName,CreatedAt,DisplayPosition,Kind,ParentNo) VALUES
      (10,3,N'THỰC HÀNH','2026-11-10T08:03:00',1,'C',2),
      (10,5,N'Phòng ôn tập','2026-11-10T08:04:00',2,'V',2),
      (20,3,N'hen-lich','2026-11-10T09:02:00',0,'T',2),
      (20,4,N'Phòng đội','2026-11-10T09:03:00',1,'V',2);
    INSERT dbo.Channel (ServerID,ChannelNo,ChannelName,CreatedAt,DisplayPosition,Kind,ParentNo) VALUES
      (10,4,N'hoi-sql','2026-11-10T08:05:00',0,'T',3),
      (10,6,N'bai-nop','2026-11-10T08:06:00',1,'T',3);
    UPDATE dbo.TextChannel SET SlowModeSeconds=10 WHERE ServerID=10 AND ChannelNo=4;
    UPDATE dbo.VoiceChannel SET UserLimit=12, Bitrate=96000 WHERE ServerID=10 AND ChannelNo=5;
    UPDATE dbo.AnnouncementChannel SET AllowFollow=1 WHERE ServerID=10 AND ChannelNo=7;

    INSERT dbo.[Message] (ServerID,ChannelNo,MessageNo,SenderID,Body,SentAt,IsEdited,ParentMessageNo) VALUES
      (10,4,1,1,N'Khóa của thành viên gồm những cột nào?','2026-11-24T08:00:00',0,NULL),
      (10,7,1,1,N'Nộp bài thực hành trước thứ Sáu.','2026-11-24T09:00:00',1,NULL),
      (10,1,1,3,N'Chào cả lớp!','2026-11-24T09:05:00',0,NULL),
      (20,3,1,4,N'Tối thứ Sáu đội mình tập nhé?','2026-11-24T18:00:00',0,NULL);
    INSERT dbo.[Message] (ServerID,ChannelNo,MessageNo,SenderID,Body,SentAt,IsEdited,ParentMessageNo) VALUES
      (10,4,2,2,N'Dùng ServerID và UserID.','2026-11-24T08:02:00',0,1),
      (10,4,3,3,N'Mình gửi hai hình minh họa.','2026-11-24T08:03:00',0,1),
      (20,3,2,2,N'Mình tham gia.','2026-11-24T18:02:00',0,1);
    INSERT dbo.[Message] (ServerID,ChannelNo,MessageNo,SenderID,Body,SentAt,IsEdited,ParentMessageNo) VALUES
      (10,4,4,1,N'Mình hiểu rồi, cảm ơn Bình!','2026-11-24T08:05:00',0,2);
    INSERT dbo.Attachment (ServerID,ChannelNo,MessageNo,FileNo,FileName,StoragePath,FileType) VALUES
      (10,4,3,1,N'chen.png',N'/files/chen.png',N'image/png'),
      (10,4,3,2,N'keys.pdf',N'/files/keys.pdf',N'application/pdf'),
      (10,7,1,1,N'yeu-cau.pdf',N'/files/yeu-cau.pdf',N'application/pdf');
    INSERT dbo.ReactionType (Code) VALUES (N'👍'),(N'❤️'),(N'🎉');
    INSERT dbo.ReactsWith (ServerID,ChannelNo,MessageNo,UserID,Code,ReactedAt) VALUES
      (10,4,2,1,N'👍','2026-11-24T08:06:00'),(10,4,2,1,N'❤️','2026-11-24T08:06:10'),
      (10,4,2,3,N'👍','2026-11-24T08:07:00'),(10,4,3,2,N'🎉','2026-11-24T08:08:00'),
      (20,3,1,3,N'👍','2026-11-24T18:05:00');
    INSERT dbo.Invitation (InviteCode,ServerID,UserID,CreatedAt,ExpiresAt,MaxUses) VALUES
      ('SQL-LAB',10,2,'2026-11-24T08:00:00','2026-12-01T08:00:00',10),
      ('SQL-OLD',10,1,'2026-11-10T08:00:00','2026-11-15T08:00:00',5),
      ('GAME-NIGHT',20,4,'2026-11-24T10:00:00','2026-11-30T10:00:00',8);
    INSERT dbo.CustomEmoji (ServerID,EmojiNo,EmojiName,ImagePath,CreatedAt) VALUES
      (10,1,N'sql_ok',N'/emoji/sql_ok.png','2026-11-11T10:00:00'),
      (20,1,N'gg',N'/emoji/gg.png','2026-11-12T10:00:00');
END TRY
BEGIN CATCH
    THROW;
END CATCH;
