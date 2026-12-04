-- The League Vault: presentation demo queries
-- Run each one by highlighting it and pressing Ctrl+Enter (or F9) so the results show in a grid.

------------------------------------------------------------
-- 1. INSERT + RETRIEVE
-- Matt Delaney picks up Jalen McMillan off waivers and drops Kyle Williams.
------------------------------------------------------------
INSERT INTO WAIVER (WaiverID, TeamID, AddedPlayerID, DroppedPlayerID, WaiverDate, Priority)
VALUES (1074, 2504, 1274, 1383, DATE '2025-12-24', 5);

-- Retrieve it back with names instead of IDs (joins WAIVER -> TEAM -> OWNER -> PLAYER twice)
SELECT w.WaiverID, o.Name AS Owner, t.TeamName,
       pa.Name AS Added, pd.Name AS Dropped, w.WaiverDate
FROM WAIVER w
JOIN TEAM t   ON t.TeamID = w.TeamID
JOIN OWNER o  ON o.OwnerID = t.OwnerID
LEFT JOIN PLAYER pa ON pa.PlayerID = w.AddedPlayerID
LEFT JOIN PLAYER pd ON pd.PlayerID = w.DroppedPlayerID
WHERE w.WaiverID = 1074;

-- Undo the demo insert so the demo can be run again
ROLLBACK;

------------------------------------------------------------
-- 2. CONSTRAINT TESTS (these SHOULD fail)
------------------------------------------------------------
-- Rule 5: leagues must have 8, 10, 12, or 14 teams -> ORA-02290 check constraint violated
INSERT INTO LEAGUE VALUES (2, 'Bad League', 'PPR', 9);

-- Referential integrity: owner 99 doesn't exist -> ORA-02291 parent key not found
INSERT INTO TEAM VALUES (9999, 1, 99, 'Ghost Team', 2025);

------------------------------------------------------------
-- 3. ALL-TIME STANDINGS (regular season, weeks 1-14, all 5 seasons)
-- Works across team name changes because TEAM links every season back to the OWNER.
------------------------------------------------------------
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

------------------------------------------------------------
-- 4. CHAMPIONS (winner of each week 17 final; winner is derived from the scores)
------------------------------------------------------------
SELECT t.Season, o.Name AS Champion, t.TeamName,
       GREATEST(m.HomeScore, m.AwayScore) AS WinningScore,
       LEAST(m.HomeScore, m.AwayScore) AS LosingScore
FROM MATCHUP m
JOIN TEAM t  ON t.TeamID = CASE WHEN m.HomeScore > m.AwayScore THEN m.HomeTeamID ELSE m.AwayTeamID END
JOIN OWNER o ON o.OwnerID = t.OwnerID
WHERE m.Week = 17
ORDER BY t.Season;

------------------------------------------------------------
-- 5. TOP 5 SINGLE-WEEK SCORES EVER
------------------------------------------------------------
WITH scores AS (
  SELECT HomeTeamID AS TeamID, Week, HomeScore AS Score FROM MATCHUP
  UNION ALL
  SELECT AwayTeamID, Week, AwayScore FROM MATCHUP
)
SELECT o.Name AS Owner, t.TeamName, t.Season, s.Week, s.Score
FROM scores s
JOIN TEAM t  ON t.TeamID = s.TeamID
JOIN OWNER o ON o.OwnerID = t.OwnerID
ORDER BY s.Score DESC
FETCH FIRST 5 ROWS ONLY;

------------------------------------------------------------
-- 6. HEAD-TO-HEAD: Matt Delaney vs Sean Gallagher (all games, incl. playoffs)
-- Joins TEAM twice: once for the home side, once for the away side.
------------------------------------------------------------
SELECT h.Season, m.Week,
       oh.Name AS Home, m.HomeScore,
       oa.Name AS Away, m.AwayScore,
       CASE WHEN m.HomeScore > m.AwayScore THEN oh.Name ELSE oa.Name END AS Winner
FROM MATCHUP m
JOIN TEAM h   ON h.TeamID = m.HomeTeamID
JOIN TEAM a   ON a.TeamID = m.AwayTeamID
JOIN OWNER oh ON oh.OwnerID = h.OwnerID
JOIN OWNER oa ON oa.OwnerID = a.OwnerID
WHERE (oh.Name = 'Matt Delaney' AND oa.Name = 'Sean Gallagher')
   OR (oh.Name = 'Sean Gallagher' AND oa.Name = 'Matt Delaney')
ORDER BY h.Season, m.Week;

------------------------------------------------------------
-- 7. DERIVED FANTASY POINTS (rule 17)
-- Points are never stored. They're calculated from raw stats using the league's scoring type.
-- Breakdown of the 2025 champion's starting lineup in the final (team 2502, week 17).
------------------------------------------------------------
SELECT r.LineupSlot, p.Name, p.Position,
       ROUND(  s.PassYds * 0.04 + s.PassTDs * 4 - s.IntsThrown * 2
             + s.RushYds * 0.1 + s.RushTDs * 6
             + s.Receptions * CASE l.ScoringType WHEN 'PPR' THEN 1 WHEN 'Half-PPR' THEN 0.5 ELSE 0 END
             + s.RecYds * 0.1 + s.RecTDs * 6 - s.Fumbles * 2
             + (s.FGAttempted - s.FGMissed) * 3 - s.FGMissed + s.XPMade - s.XPMissed
             + s.Sacks + s.DefInts * 2 + s.FumRec * 2 + s.Safeties * 2 + s.DefTDs * 6
             + CASE WHEN p.Position <> 'DEF' THEN 0
                    WHEN s.PtsAllowed = 0  THEN 10 WHEN s.PtsAllowed <= 6  THEN 7
                    WHEN s.PtsAllowed <= 13 THEN 4 WHEN s.PtsAllowed <= 20 THEN 1
                    WHEN s.PtsAllowed <= 27 THEN 0 WHEN s.PtsAllowed <= 34 THEN -1 ELSE -4 END
       , 2) AS FantasyPoints
FROM ROSTER r
JOIN TEAM t   ON t.TeamID = r.TeamID
JOIN LEAGUE l ON l.LeagueID = t.LeagueID
JOIN PLAYER p ON p.PlayerID = r.PlayerID
JOIN WEEKLY_STATS s ON s.PlayerID = r.PlayerID AND s.Season = t.Season AND s.Week = r.Week
WHERE r.TeamID = 2502 AND r.Week = 17 AND r.LineupSlot <> 'BENCH'
ORDER BY FantasyPoints DESC;

-- Add those up and compare to the score stored in MATCHUP (they match: 154.24)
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

------------------------------------------------------------
-- 8. TRADE LOOKUP (the ternary relationship: trade + player + receiving team)
------------------------------------------------------------
SELECT tr.TradeID, tr.TradeDate, p.Name AS Player, p.Position,
       o.Name AS ReceivedBy, t.TeamName
FROM TRADE tr
JOIN TRADE_PLAYER tp ON tp.TradeID = tr.TradeID
JOIN PLAYER p        ON p.PlayerID = tp.PlayerID
JOIN TEAM t          ON t.TeamID = tp.ReceivingTeamID
JOIN OWNER o         ON o.OwnerID = t.OwnerID
WHERE t.Season = 2025
ORDER BY tr.TradeDate, tr.TradeID;
