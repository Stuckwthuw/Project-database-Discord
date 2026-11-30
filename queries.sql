USE DiscordPart1;
GO
-- Phần I · Tài khoản và thành viên
-- Q01. Hồ sơ công khai của mỗi người dùng. LEFT JOIN giữ cả người chưa lập hồ sơ.
SELECT u.UserID,u.UserName,p.Bio,p.AvatarURL
FROM dbo.[User] u LEFT JOIN dbo.UserProfile p ON p.ProfileID=u.ProfileID
ORDER BY u.UserID;

-- Q02. An đã liên kết tài khoản nào? Mỗi giá trị đa trị cho một dòng.
SELECT u.UserName,c.Platform,c.ExternalUserName
FROM dbo.[User] u JOIN dbo.ConnectedAccounts c ON c.UserID=u.UserID
WHERE u.UserID=1 ORDER BY c.Platform,c.ExternalUserName;

-- Q03. Bình có nickname và vai trò nào ở từng server đã tham gia?
SELECT s.ServerName,m.Nickname,r.RoleName
FROM dbo.Joins m
JOIN dbo.[Server] s ON s.ServerID=m.ServerID
LEFT JOIN dbo.HoldsRole mr ON mr.ServerID=m.ServerID AND mr.UserID=m.UserID
LEFT JOIN dbo.[Role] r ON r.ServerID=mr.ServerID AND r.RoleNo=mr.RoleNo
WHERE m.UserID=2 ORDER BY m.ServerID,r.RoleNo;

-- Phần II · Tin nhắn, tệp và cảm xúc
-- Q04. Đọc #hoi-sql theo thời gian, hiện cả nội dung tin được trả lời.
SELECT m.MessageNo,m.SentAt,sm.Nickname,m.Body,p.Body AS ReplyToBody
FROM dbo.[Message] m
JOIN dbo.Joins sm ON sm.ServerID=m.ServerID AND sm.UserID=m.SenderID
LEFT JOIN dbo.[Message] p ON p.ServerID=m.ServerID AND p.ChannelNo=m.ChannelNo AND p.MessageNo=m.ParentMessageNo
WHERE m.ServerID=10 AND m.ChannelNo=4 ORDER BY m.SentAt,m.MessageNo;

-- Q05. Các tệp thuộc riêng tin 3 trong #hoi-sql của server 10.
SELECT a.FileNo,a.FileName,a.FileType,a.StoragePath
FROM dbo.Attachment a
WHERE a.ServerID=10 AND a.ChannelNo=4 AND a.MessageNo=3 ORDER BY a.FileNo;

-- Q06. Ai đã dùng loại cảm xúc nào trên tin 2? Mỗi dòng là một bộ ba.
SELECT u.UserName,t.Code,r.ReactedAt
FROM dbo.ReactsWith r JOIN dbo.[User] u ON u.UserID=r.UserID
JOIN dbo.ReactionType t ON t.Code=r.Code
WHERE r.ServerID=10 AND r.ChannelNo=4 AND r.MessageNo=2 ORDER BY r.ReactedAt,r.UserID;

-- Phần III · Thống kê
-- Q07. Đếm tin theo từng kênh có quyền nhận tin, kể cả kênh chưa có tin.
SELECT c.ServerID,c.ChannelNo,c.ChannelName,COUNT(m.MessageNo) AS MessageCount
FROM dbo.Channel c LEFT JOIN dbo.[Message] m ON m.ServerID=c.ServerID AND m.ChannelNo=c.ChannelNo
WHERE c.Kind IN ('T','A')
GROUP BY c.ServerID,c.ChannelNo,c.ChannelName ORDER BY c.ServerID,c.ChannelNo;

-- Q08. Server nào có ít nhất ba thành viên? Hai server có thể trùng tên.
SELECT s.ServerID,s.ServerName,COUNT(*) AS Members
FROM dbo.[Server] s JOIN dbo.Joins m ON m.ServerID=s.ServerID
GROUP BY s.ServerID,s.ServerName HAVING COUNT(*)>=3
ORDER BY Members DESC,s.ServerID;

-- Q09. Thành viên nào chưa từng gửi tin trong chính server họ đã tham gia?
SELECT sm.ServerID,sm.UserID,sm.Nickname
FROM dbo.Joins sm
WHERE NOT EXISTS (SELECT 1 FROM dbo.[Message] m WHERE m.ServerID=sm.ServerID AND m.SenderID=sm.UserID)
ORDER BY sm.ServerID,sm.UserID;

-- Phần IV · Truy vấn nghiệp vụ nâng cao
-- Q10. Self join: liệt kê các channel con trực tiếp của danh mục HỌC TẬP.
SELECT child.ServerID,child.ChannelNo,child.ChannelName,child.ParentNo
FROM dbo.Channel AS parent
JOIN dbo.Channel AS child
    ON child.ServerID=parent.ServerID AND child.ParentNo=parent.ChannelNo
WHERE parent.ServerID=10 AND parent.ChannelNo=2
ORDER BY child.ChannelNo;

-- Q11. Truy vấn con tương quan: đếm reaction riêng cho từng tin nhắn.
SELECT currentMessage.ServerID,currentMessage.ChannelNo,currentMessage.MessageNo,
       (SELECT COUNT(*)
        FROM dbo.ReactsWith AS reaction
        WHERE reaction.ServerID=currentMessage.ServerID
          AND reaction.ChannelNo=currentMessage.ChannelNo
          AND reaction.MessageNo=currentMessage.MessageNo) AS Reactions
FROM dbo.[Message] AS currentMessage
ORDER BY currentMessage.ServerID,currentMessage.ChannelNo,currentMessage.MessageNo;

-- Q12. Lời mời trong thời hạn tại trưa 26/11/2026. ERD chỉ lưu giới hạn MaxUses.
SELECT i.InviteCode,s.ServerName,sm.Nickname AS Creator,i.ExpiresAt,i.MaxUses
FROM dbo.Invitation i JOIN dbo.[Server] s ON s.ServerID=i.ServerID
JOIN dbo.Joins sm ON sm.ServerID=i.ServerID AND sm.UserID=i.UserID
WHERE i.CreatedAt<='2026-11-26T12:00:00' AND i.ExpiresAt>'2026-11-26T12:00:00'
ORDER BY i.InviteCode;
