USE DiscordPart1;
GO
-- Phần I · Tài khoản và thành viên
-- Q01. Hồ sơ công khai của mỗi người dùng. LEFT JOIN giữ cả người chưa lập hồ sơ.
SELECT u.UserID,u.UserName,p.Bio,p.AvatarURL
FROM dbo.AppUser u LEFT JOIN dbo.UserProfile p ON p.UserID=u.UserID
ORDER BY u.UserID;

-- Q02. An đã liên kết tài khoản nào? Mỗi giá trị đa trị cho một dòng.
SELECT u.UserName,c.Platform,c.ExternalUserName
FROM dbo.AppUser u JOIN dbo.UserConnection c ON c.UserID=u.UserID
WHERE u.UserID=1 ORDER BY c.Platform,c.ExternalUserName;

-- Q03. Bình có nickname và vai trò nào ở từng server đã tham gia?
SELECT s.ServerName,m.Nickname,r.RoleName
FROM dbo.ServerMember m
JOIN dbo.DiscordServer s ON s.ServerID=m.ServerID
LEFT JOIN dbo.MemberRole mr ON mr.ServerID=m.ServerID AND mr.UserID=m.UserID
LEFT JOIN dbo.ServerRole r ON r.ServerID=mr.ServerID AND r.RoleNo=mr.RoleNo
WHERE m.UserID=2 ORDER BY m.ServerID,r.RoleNo;

-- Phần II · Tin nhắn, tệp và cảm xúc
-- Q04. Đọc #hoi-sql theo thời gian, hiện cả nội dung tin được trả lời.
SELECT m.MessageNo,m.SentAt,sm.Nickname,m.Body,p.Body AS ReplyToBody
FROM dbo.ChatMessage m
JOIN dbo.ServerMember sm ON sm.ServerID=m.ServerID AND sm.UserID=m.AuthorID
LEFT JOIN dbo.ChatMessage p ON p.ServerID=m.ServerID AND p.ChannelNo=m.ChannelNo AND p.MessageNo=m.ReplyToNo
WHERE m.ServerID=10 AND m.ChannelNo=4 ORDER BY m.SentAt,m.MessageNo;

-- Q05. Các tệp thuộc riêng tin 3 trong #hoi-sql của server 10.
SELECT a.FileNo,a.FileName,a.FileType,a.StoragePath
FROM dbo.Attachment a
WHERE a.ServerID=10 AND a.ChannelNo=4 AND a.MessageNo=3 ORDER BY a.FileNo;

-- Q06. Ai đã dùng loại cảm xúc nào trên tin 2? Mỗi dòng là một bộ ba.
SELECT u.UserName,t.Code,r.ReactedAt
FROM dbo.Reaction r JOIN dbo.AppUser u ON u.UserID=r.UserID
JOIN dbo.ReactionType t ON t.Code=r.Code
WHERE r.ServerID=10 AND r.ChannelNo=4 AND r.MessageNo=2 ORDER BY r.ReactedAt,r.UserID;

-- Phần III · Thống kê
-- Q07. Đếm tin theo từng kênh có quyền nhận tin, kể cả kênh chưa có tin.
SELECT c.ServerID,c.ChannelNo,c.ChannelName,COUNT(m.MessageNo) AS MessageCount
FROM dbo.Channel c LEFT JOIN dbo.ChatMessage m ON m.ServerID=c.ServerID AND m.ChannelNo=c.ChannelNo
WHERE c.Kind IN ('T','A')
GROUP BY c.ServerID,c.ChannelNo,c.ChannelName ORDER BY c.ServerID,c.ChannelNo;

-- Q08. Server nào có ít nhất ba thành viên? Hai server có thể trùng tên.
SELECT s.ServerID,s.ServerName,COUNT(*) AS Members
FROM dbo.DiscordServer s JOIN dbo.ServerMember m ON m.ServerID=s.ServerID
GROUP BY s.ServerID,s.ServerName HAVING COUNT(*)>=3
ORDER BY Members DESC,s.ServerID;

-- Q09. Thành viên nào chưa từng gửi tin trong chính server họ đã tham gia?
SELECT sm.ServerID,sm.UserID,sm.Nickname
FROM dbo.ServerMember sm
WHERE NOT EXISTS (SELECT 1 FROM dbo.ChatMessage m WHERE m.ServerID=sm.ServerID AND m.AuthorID=sm.UserID)
ORDER BY sm.ServerID,sm.UserID;

-- Phần IV · Truy vấn nghiệp vụ nâng cao
-- Q10. Liệt kê mọi hậu duệ của danh mục HỌC TẬP, kể cả kênh nằm sâu hai cấp.
;WITH Tree AS (
    SELECT ServerID,ChannelNo,ChannelName,ParentNo,1 AS Depth
    FROM dbo.Channel WHERE ServerID=10 AND ParentNo=2
    UNION ALL
    SELECT c.ServerID,c.ChannelNo,c.ChannelName,c.ParentNo,t.Depth+1
    FROM dbo.Channel c JOIN Tree t ON c.ServerID=t.ServerID AND c.ParentNo=t.ChannelNo
)
SELECT ChannelNo,ChannelName,ParentNo,Depth FROM Tree ORDER BY Depth,ChannelNo
OPTION (MAXRECURSION 0);

-- Q11. Xếp hạng tin theo số reaction trong từng server, đồng hạng nếu bằng nhau.
;WITH Totals AS (
    SELECT m.ServerID,m.ChannelNo,m.MessageNo,COUNT(r.UserID) AS Reactions
    FROM dbo.ChatMessage m LEFT JOIN dbo.Reaction r
        ON r.ServerID=m.ServerID AND r.ChannelNo=m.ChannelNo AND r.MessageNo=m.MessageNo
    GROUP BY m.ServerID,m.ChannelNo,m.MessageNo
)
SELECT ServerID,ChannelNo,MessageNo,Reactions,
       DENSE_RANK() OVER (PARTITION BY ServerID ORDER BY Reactions DESC) AS Position
FROM Totals ORDER BY ServerID,Position,ChannelNo,MessageNo;

-- Q12. Lời mời trong thời hạn tại trưa 26/11/2026. ERD chỉ lưu giới hạn MaxUses.
SELECT i.InviteCode,s.ServerName,sm.Nickname AS Creator,i.ExpiresAt,i.MaxUses
FROM dbo.Invitation i JOIN dbo.DiscordServer s ON s.ServerID=i.ServerID
JOIN dbo.ServerMember sm ON sm.ServerID=i.ServerID AND sm.UserID=i.CreatorID
WHERE i.CreatedAt<='2026-11-26T12:00:00' AND i.ExpiresAt>'2026-11-26T12:00:00'
ORDER BY i.InviteCode;
