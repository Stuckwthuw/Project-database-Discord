-- Chạy trên bộ dữ liệu mẫu vừa nạp, trong cửa sổ SSMS không có giao dịch mở.
USE DiscordPart1;
GO
IF DB_NAME() <> N'DiscordPart1' OR @@TRANCOUNT <> 0
    THROW 51200, N'Cần chạy trên DiscordPart1 và ngoài giao dịch.', 1;
SET NOCOUNT ON;
IF (SELECT COUNT(*) FROM dbo.AppUser) <> 6 OR (SELECT COUNT(*) FROM dbo.Channel) <> 11
   OR (SELECT COUNT(*) FROM dbo.ChatMessage) <> 8 OR (SELECT COUNT(*) FROM dbo.Reaction) <> 5
   THROW 51201, N'Hãy chạy trên bộ dữ liệu minh họa ban đầu.', 1;
IF EXISTS (
    SELECT 1 FROM dbo.Channel c
    LEFT JOIN (
        SELECT ServerID,ChannelNo,'C' AS Kind FROM dbo.CategoryChannel
        UNION ALL SELECT ServerID,ChannelNo,'T' FROM dbo.TextChannel
        UNION ALL SELECT ServerID,ChannelNo,'V' FROM dbo.VoiceChannel
        UNION ALL SELECT ServerID,ChannelNo,'A' FROM dbo.AnnouncementChannel
    ) s ON c.ServerID=s.ServerID AND c.ChannelNo=s.ChannelNo
    GROUP BY c.ServerID,c.ChannelNo,c.Kind
    HAVING COUNT(s.Kind)<>1 OR MAX(s.Kind)<>c.Kind
) THROW 51202, N'Phân loại kênh sai.', 1;

DECLARE @cases TABLE (CaseNo int PRIMARY KEY, RuleName nvarchar(120), Expected int, TestSQL nvarchar(max));
INSERT @cases VALUES
 (1,N'Người giữ vai trò phải thuộc server',547,N'INSERT dbo.MemberRole VALUES(20,5,1)'),
 (2,N'Kênh thoại không nhận tin',51005,N'INSERT dbo.ChatMessage(ServerID,ChannelNo,MessageNo,AuthorID,Body) VALUES(10,5,99,1,N''test'')'),
 (3,N'Cây danh mục không có chu trình',51002,N'UPDATE dbo.Channel SET ParentNo=3 WHERE ServerID=10 AND ChannelNo=2'),
 (4,N'Chuỗi trả lời không có chu trình',51006,N'UPDATE dbo.ChatMessage SET ReplyToNo=4 WHERE ServerID=10 AND ChannelNo=4 AND MessageNo=1'),
 (5,N'Bảng con bắt buộc khi kênh còn tồn tại',51003,N'DELETE dbo.TextChannel WHERE ServerID=10 AND ChannelNo=4'),
 (6,N'Mỗi kênh chỉ thuộc một loại',51008,N'INSERT dbo.VoiceChannel(ServerID,ChannelNo) VALUES(10,4)'),
 (7,N'Bộ ba reaction là duy nhất',2627,N'INSERT dbo.Reaction SELECT * FROM dbo.Reaction WHERE ServerID=10 AND ChannelNo=4 AND MessageNo=2 AND UserID=3'),
 (8,N'Tác giả phải thuộc server chứa kênh',547,N'INSERT dbo.ChatMessage(ServerID,ChannelNo,MessageNo,AuthorID,Body) VALUES(20,3,99,5,N''test'')');
DECLARE @n int=1, @expected int, @actual int, @sql nvarchar(max), @detail nvarchar(2048);
WHILE @n <= (SELECT COUNT(*) FROM @cases)
BEGIN
    SELECT @sql=TestSQL,@expected=Expected FROM @cases WHERE CaseNo=@n;
    SET @actual=0;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC sys.sp_executesql @sql;
        ROLLBACK TRANSACTION;
    END TRY
    BEGIN CATCH
        SELECT @actual=ERROR_NUMBER(), @detail=ERROR_MESSAGE();
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
    END CATCH;
    IF @actual<>@expected
    BEGIN
        SET @detail=CONCAT(N'Phép thử ',@n,N': mong đợi lỗi ',@expected,N', nhận ',@actual,N'. ',IIF(@actual=0,N'Câu lệnh được chấp nhận.',@detail));
        THROW 51203,@detail,1;
    END;
    SET @n+=1;
END;
SELECT CaseNo, RuleName, Expected AS ExpectedError, N'PASS' AS Result FROM @cases ORDER BY CaseNo;
