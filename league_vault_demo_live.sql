-- LIVE DEMO: click inside each query, press Ctrl+Enter, go to the next one.

-- 1. INSERT: Delaney picks up Jalen McMillan, drops Kyle Williams
INSERT INTO WAIVER (WaiverID, TeamID, AddedPlayerID, DroppedPlayerID, WaiverDate, Priority)
VALUES (1074, 2504, 1274, 1383, DATE '2025-12-24', 5);

-- 1b. RETRIEVE it with names
SELECT w.WaiverID, o.Name AS Owner, t.TeamName,
       pa.Name AS Added, pd.Name AS Dropped, w.WaiverDate
FROM WAIVER w
JOIN TEAM t   ON t.TeamID = w.TeamID
JOIN OWNER o  ON o.OwnerID = t.OwnerID
LEFT JOIN PLAYER pa ON pa.PlayerID = w.AddedPlayerID
LEFT JOIN PLAYER pd ON pd.PlayerID = w.DroppedPlayerID
WHERE w.WaiverID = 1074;

-- 2. CONSTRAINT TEST: a 9-team league is rejected (ORA-02290)
INSERT INTO LEAGUE VALUES (2, 'Bad League', 'PPR', 9);

-- 3. ALL-TIME STANDINGS (regular season, all 5 seasons)
WITH results AS (
  SELECT HomeTeamID AS TeamID, HomeScore AS PF, AwayScore AS PA FROM MATCHUP WHERE Week <= 14
  UNION ALL
  SELECT AwayTeamID, AwayScore, HomeScore FROM MATCHUP WHERE Week <= 14
)
SELECT o.Name AS Owner,
       SUM(CASE WHEN r.PF > r.PA THEN 1 ELSE 0 END) AS Wins,
       SUM(CASE WHEN r.PF < r.PA THEN 1 ELSE 0 END) AS Losses,
       ROUND(SUM(r.PF), 2) AS PointsFor
FROM results r
JOIN TEAM t  ON t.TeamID = r.TeamID
JOIN OWNER o ON o.OwnerID = t.OwnerID
GROUP BY o.Name
ORDER BY Wins DESC, PointsFor DESC;

-- 4. CHAMPIONS (winner of each week 17 final)
SELECT t.Season, o.Name AS Champion, t.TeamName,
       GREATEST(m.HomeScore, m.AwayScore) AS WinningScore,
       LEAST(m.HomeScore, m.AwayScore) AS LosingScore
FROM MATCHUP m
JOIN TEAM t  ON t.TeamID = CASE WHEN m.HomeScore > m.AwayScore THEN m.HomeTeamID ELSE m.AwayTeamID END
JOIN OWNER o ON o.OwnerID = t.OwnerID
WHERE m.Week = 17
ORDER BY t.Season;

-- 5. DERIVED POINTS: calculated from raw stats = stored score (154.24)
SELECT m.HomeScore AS StoredScore,
       (SELECT ROUND(SUM(  s.PassYds * 0.04 + s.PassTDs * 4 - s.IntsThrown * 2
                         + s.RushYds * 0.1 + s.RushTDs * 6
                         + s.Receptions * CASE l.ScoringType WHEN 'PPR' THEN 1 WHEN 'Half-PPR' THEN 0.5 ELSE 0 END
                         + s.RecYds * 0.1 + s.RecTDs * 6 - s.Fumbles * 2
                         + (s.FGAttempted - s.FGMissed) * 3 - s.FGMissed + s.XPMade - s.XPMissed
                         + s.Sacks + s.DefInts * 2 + s.FumRec * 2 + s.Safeties * 2 + s.DefTDs * 6
                         + CASE WHEN p.Position <> 'DEF' THEN 0
                                WHEN s.PtsAllowed = 0  THEN 10 WHEN s.PtsAllowed <= 6  THEN 7
                                WHEN s.PtsAllowed <= 13 THEN 4 WHEN s.PtsAllowed <= 20 THEN 1
                                WHEN s.PtsAllowed <= 27 THEN 0 WHEN s.PtsAllowed <= 34 THEN -1 ELSE -4 END), 2)
        FROM ROSTER r
        JOIN TEAM t   ON t.TeamID = r.TeamID
        JOIN LEAGUE l ON l.LeagueID = t.LeagueID
        JOIN PLAYER p ON p.PlayerID = r.PlayerID
        JOIN WEEKLY_STATS s ON s.PlayerID = r.PlayerID AND s.Season = t.Season AND s.Week = r.Week
        WHERE r.TeamID = 2502 AND r.Week = 17 AND r.LineupSlot <> 'BENCH') AS CalculatedScore
FROM MATCHUP m
WHERE m.Week = 17 AND m.HomeTeamID = 2502;

-- AFTER THE DEMO: undo the insert so it can be run again
ROLLBACK;
