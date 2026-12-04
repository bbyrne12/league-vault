-- The League Vault: data integrity tests
-- Click inside each query and press Ctrl+Enter. Every query should return 0.

-- TEST 1: Every stored matchup score equals the score calculated from raw stats
-- (890 team scores = 445 matchups x 2 teams). Expect 0 mismatches.
SELECT COUNT(*) AS ScoreMismatches FROM (
  SELECT r.TeamID, r.Week,
         ROUND(SUM(s.PassYds*0.04 + s.PassTDs*4 - s.IntsThrown*2 + s.RushYds*0.1 + s.RushTDs*6
           + s.Receptions + s.RecYds*0.1 + s.RecTDs*6 - s.Fumbles*2
           + (s.FGAttempted - s.FGMissed)*3 - s.FGMissed + s.XPMade - s.XPMissed
           + s.Sacks + s.DefInts*2 + s.FumRec*2 + s.Safeties*2 + s.DefTDs*6
           + CASE WHEN p.Position <> 'DEF' THEN 0 WHEN s.PtsAllowed = 0 THEN 10 WHEN s.PtsAllowed <= 6 THEN 7
                  WHEN s.PtsAllowed <= 13 THEN 4 WHEN s.PtsAllowed <= 20 THEN 1 WHEN s.PtsAllowed <= 27 THEN 0
                  WHEN s.PtsAllowed <= 34 THEN -1 ELSE -4 END), 2) AS Calc
  FROM ROSTER r JOIN TEAM t ON t.TeamID = r.TeamID JOIN PLAYER p ON p.PlayerID = r.PlayerID
  JOIN WEEKLY_STATS s ON s.PlayerID = r.PlayerID AND s.Season = t.Season AND s.Week = r.Week
  WHERE r.LineupSlot <> 'BENCH'
  GROUP BY r.TeamID, r.Week) c
JOIN MATCHUP m ON c.Week = m.Week AND (c.TeamID = m.HomeTeamID OR c.TeamID = m.AwayTeamID)
WHERE ABS(c.Calc - CASE WHEN c.TeamID = m.HomeTeamID THEN m.HomeScore ELSE m.AwayScore END) > 0.01;

-- TEST 2: Every team has exactly 18 players every week (rule 10). Expect 0.
SELECT COUNT(*) AS BadRosterSizes FROM (
  SELECT TeamID, Week FROM ROSTER GROUP BY TeamID, Week HAVING COUNT(*) <> 18);

-- TEST 3: No player is on two teams in the same week (rule 11). Expect 0.
SELECT COUNT(*) AS DoubleRostered FROM (
  SELECT t.Season, r.Week, r.PlayerID FROM ROSTER r JOIN TEAM t ON t.TeamID = r.TeamID
  GROUP BY t.Season, r.Week, r.PlayerID HAVING COUNT(*) > 1);

-- TEST 4: Constraint tests (these SHOULD fail with an error)
INSERT INTO LEAGUE VALUES (2, 'Bad League', 'PPR', 9);
INSERT INTO TEAM VALUES (9999, 1, 99, 'Ghost Team', 2025);
