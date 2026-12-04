-- The League Vault: CREATE TABLE script
-- CSC 4480 Final Project
-- Run with F5 (Run Script). Drops run first so the script can be re-run.

DROP TABLE WAIVER CASCADE CONSTRAINTS;
DROP TABLE TRADE_PLAYER CASCADE CONSTRAINTS;
DROP TABLE TRADE CASCADE CONSTRAINTS;
DROP TABLE DRAFT_PICK CASCADE CONSTRAINTS;
DROP TABLE DRAFT CASCADE CONSTRAINTS;
DROP TABLE MATCHUP CASCADE CONSTRAINTS;
DROP TABLE WEEKLY_STATS CASCADE CONSTRAINTS;
DROP TABLE ROSTER CASCADE CONSTRAINTS;
DROP TABLE TEAM CASCADE CONSTRAINTS;
DROP TABLE PLAYER CASCADE CONSTRAINTS;
DROP TABLE OWNER CASCADE CONSTRAINTS;
DROP TABLE LEAGUE CASCADE CONSTRAINTS;

-- Rules 1, 4, 5
CREATE TABLE LEAGUE (
  LeagueID     NUMBER        PRIMARY KEY,
  Name         VARCHAR2(50)  NOT NULL,
  ScoringType  VARCHAR2(10)  NOT NULL CHECK (ScoringType IN ('PPR','Half-PPR','Standard')),
  NumTeams     NUMBER        NOT NULL CHECK (NumTeams IN (8,10,12,14))
);

-- Rule 2
CREATE TABLE OWNER (
  OwnerID  NUMBER         PRIMARY KEY,
  Name     VARCHAR2(50)   NOT NULL,
  Email    VARCHAR2(100)  UNIQUE
);

-- Rule 3
CREATE TABLE PLAYER (
  PlayerID  NUMBER        PRIMARY KEY,
  Name      VARCHAR2(50)  NOT NULL,
  Position  VARCHAR2(3)   NOT NULL CHECK (Position IN ('QB','RB','WR','TE','K','DEF')),
  NFLTeam   VARCHAR2(3)
);

-- Rules 6, 7, 8, 9
CREATE TABLE TEAM (
  TeamID    NUMBER        PRIMARY KEY,
  LeagueID  NUMBER        NOT NULL,
  OwnerID   NUMBER        NOT NULL,
  TeamName  VARCHAR2(50),
  Season    NUMBER        NOT NULL,
  FOREIGN KEY (LeagueID) REFERENCES LEAGUE(LeagueID),
  FOREIGN KEY (OwnerID)  REFERENCES OWNER(OwnerID),
  UNIQUE (OwnerID, LeagueID, Season)
);

-- Rules 10, 13 (M:N between TEAM and PLAYER, by week; 10 starters + 8 bench)
CREATE TABLE ROSTER (
  TeamID      NUMBER       NOT NULL,
  PlayerID    NUMBER       NOT NULL,
  Week        NUMBER       NOT NULL CHECK (Week BETWEEN 1 AND 18),
  LineupSlot  VARCHAR2(5)  NOT NULL CHECK (LineupSlot IN ('QB','RB','WR','TE','FLEX','K','DEF','BENCH')),
  PRIMARY KEY (TeamID, PlayerID, Week),
  FOREIGN KEY (TeamID)   REFERENCES TEAM(TeamID),
  FOREIGN KEY (PlayerID) REFERENCES PLAYER(PlayerID)
);

-- Rule 16 (weak entity: identified by PlayerID + Season + Week)
-- Fantasy points are NOT stored (rule 17: derived in queries)
CREATE TABLE WEEKLY_STATS (
  PlayerID       NUMBER  NOT NULL,
  Season         NUMBER  NOT NULL,
  Week           NUMBER  NOT NULL CHECK (Week BETWEEN 1 AND 18),
  PassYds        NUMBER  DEFAULT 0,
  PassTDs        NUMBER  DEFAULT 0,
  Completions    NUMBER  DEFAULT 0,
  Incompletions  NUMBER  DEFAULT 0,
  IntsThrown     NUMBER  DEFAULT 0,
  RushYds        NUMBER  DEFAULT 0,
  RushTDs        NUMBER  DEFAULT 0,
  RecYds         NUMBER  DEFAULT 0,
  RecTDs         NUMBER  DEFAULT 0,
  Receptions     NUMBER  DEFAULT 0,
  Fumbles        NUMBER  DEFAULT 0,
  FGAttempted    NUMBER  DEFAULT 0,
  FGMissed       NUMBER  DEFAULT 0,
  XPMade         NUMBER  DEFAULT 0,
  XPMissed       NUMBER  DEFAULT 0,
  YdsAllowed     NUMBER  DEFAULT 0,
  PtsAllowed     NUMBER  DEFAULT 0,
  Sacks          NUMBER  DEFAULT 0,
  FumRec         NUMBER  DEFAULT 0,
  DefInts        NUMBER  DEFAULT 0,
  Safeties       NUMBER  DEFAULT 0,
  DefTDs         NUMBER  DEFAULT 0,
  PRIMARY KEY (PlayerID, Season, Week),
  FOREIGN KEY (PlayerID) REFERENCES PLAYER(PlayerID) ON DELETE CASCADE
);

-- Rules 14, 15 (winner is derived from the scores, not stored)
CREATE TABLE MATCHUP (
  MatchupID   NUMBER        PRIMARY KEY,
  HomeTeamID  NUMBER        NOT NULL,
  AwayTeamID  NUMBER        NOT NULL,
  Week        NUMBER        NOT NULL CHECK (Week BETWEEN 1 AND 18),
  HomeScore   NUMBER(6,2),
  AwayScore   NUMBER(6,2),
  FOREIGN KEY (HomeTeamID) REFERENCES TEAM(TeamID),
  FOREIGN KEY (AwayTeamID) REFERENCES TEAM(TeamID),
  CHECK (HomeTeamID <> AwayTeamID)
);

-- Rule 20 (one draft per league per season)
CREATE TABLE DRAFT (
  DraftID    NUMBER  PRIMARY KEY,
  LeagueID   NUMBER  NOT NULL,
  Year       NUMBER  NOT NULL,
  DraftDate  DATE,
  FOREIGN KEY (LeagueID) REFERENCES LEAGUE(LeagueID),
  UNIQUE (LeagueID, Year)
);

-- Rules 21, 22 (18-round snake draft)
CREATE TABLE DRAFT_PICK (
  DraftPickID  NUMBER  PRIMARY KEY,
  DraftID      NUMBER  NOT NULL,
  TeamID       NUMBER  NOT NULL,
  PlayerID     NUMBER  NOT NULL,
  Round        NUMBER  NOT NULL CHECK (Round BETWEEN 1 AND 18),
  PickNumber   NUMBER  NOT NULL,
  FOREIGN KEY (DraftID)  REFERENCES DRAFT(DraftID),
  FOREIGN KEY (TeamID)   REFERENCES TEAM(TeamID),
  FOREIGN KEY (PlayerID) REFERENCES PLAYER(PlayerID),
  UNIQUE (DraftID, PlayerID),
  UNIQUE (DraftID, PickNumber)
);

-- Rule 18
CREATE TABLE TRADE (
  TradeID    NUMBER  PRIMARY KEY,
  TradeDate  DATE    NOT NULL
);

-- Rule 19 (ternary: which player went to which team in which trade)
CREATE TABLE TRADE_PLAYER (
  TradeID          NUMBER  NOT NULL,
  PlayerID         NUMBER  NOT NULL,
  ReceivingTeamID  NUMBER  NOT NULL,
  PRIMARY KEY (TradeID, PlayerID),
  FOREIGN KEY (TradeID)         REFERENCES TRADE(TradeID),
  FOREIGN KEY (PlayerID)        REFERENCES PLAYER(PlayerID),
  FOREIGN KEY (ReceivingTeamID) REFERENCES TEAM(TeamID)
);

-- Rule 23 (a move can be an add, a drop, or both)
CREATE TABLE WAIVER (
  WaiverID         NUMBER  PRIMARY KEY,
  TeamID           NUMBER  NOT NULL,
  AddedPlayerID    NUMBER,
  DroppedPlayerID  NUMBER,
  WaiverDate       DATE    NOT NULL,
  Priority         NUMBER,
  FOREIGN KEY (TeamID)          REFERENCES TEAM(TeamID),
  FOREIGN KEY (AddedPlayerID)   REFERENCES PLAYER(PlayerID),
  FOREIGN KEY (DroppedPlayerID) REFERENCES PLAYER(PlayerID),
  CHECK (AddedPlayerID IS NOT NULL OR DroppedPlayerID IS NOT NULL)
);

COMMIT;
