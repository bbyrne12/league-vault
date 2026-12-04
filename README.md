# The League Vault

A relational database that stores a fantasy football league's full history across seasons: owners, teams, rosters, weekly lineups, matchups, drafts, trades and waiver moves. It answers questions most fantasy platforms can't, like all-time standings, championship counts and head-to-head records between owners.

CSC 4480 Principles of Database Systems, Villanova University, Fall 2026
Team: Brad Byrne, Steven Weeldreyer, Micah Bory

## Files

| File | Purpose |
|---|---|
| `league_vault_create.sql` | Drops and creates all 12 tables with primary keys, foreign keys and constraints |
| `league_vault_insert.sql` | Loads the sample data (about 36,000 rows) |
| `league_vault_demo.sql` | Full set of demo queries: insert/retrieve, constraint tests, standings, champions, top scores, head-to-head, derived points, trades |
| `league_vault_demo_live.sql` | Shorter version of the demo used in the class presentation |
| `league_vault_tests.sql` | Data integrity tests (each should return 0) and constraint tests |
| `docs/League_Vault_ER_and_Schema.docx` | ER diagram and relational schema with PKs and FKs |
| `docs/League_Vault_Queries_and_Tests.docx` | Screenshots of executed queries and test results |

## Requirements

- Oracle Database. We used the Villanova CSDB2 server (`csdb.csc.villanova.edu`).
- Oracle SQL Developer
- To reach CSDB2 from off campus, connect to the Villanova VPN first. Otherwise SQL Developer fails with "unknown host."

## Setup

1. Connect to the VPN if off campus, open SQL Developer, and connect to your Oracle account.
2. Open `league_vault_create.sql` and run it as a script (**F5**).
   - The first time, the `DROP TABLE` lines at the top show "table or view does not exist" errors. This is expected. They let the script be rerun.
   - You should then see "Table ... created" for all 12 tables.
3. Open `league_vault_insert.sql` and run it as a script (**F5**). It takes a few minutes and commits after each table.
4. Check the load:

   ```sql
   SELECT COUNT(*) FROM ROSTER;   -- 18360
   SELECT COUNT(*) FROM MATCHUP;  -- 445
   ```

Tables must be created and loaded in this order because of foreign keys: LEAGUE, OWNER, PLAYER, TEAM, ROSTER, WEEKLY_STATS, MATCHUP, DRAFT, DRAFT_PICK, TRADE, TRADE_PLAYER, WAIVER. Both scripts already follow it.

Expected row counts:

| Table | Rows | Table | Rows |
|---|---|---|---|
| LEAGUE | 1 | MATCHUP | 445 |
| OWNER | 12 | DRAFT | 5 |
| PLAYER | 654 | DRAFT_PICK | 1,080 |
| TEAM | 60 | TRADE | 15 |
| ROSTER | 18,360 | TRADE_PLAYER | 34 |
| WEEKLY_STATS | 14,837 | WAIVER | 1,073 |

## Running the demo and tests

- Open `league_vault_demo.sql`. Click inside a query and press **Ctrl+Enter** to run just that statement and see results in a grid.
- The first demo step inserts waiver 1074. Run the `ROLLBACK;` after it so the demo can be run again. Running the insert twice without a rollback gives a unique constraint error (ORA-00001).
- The constraint tests are supposed to fail: ORA-02290 (a 9-team league breaks the CHECK on NumTeams) and ORA-02291 (owner 99 doesn't exist).
- Run `league_vault_tests.sql` with **F5**. All three integrity checks should return 0.

## About the data

- **Real:** NFL weekly player and team defense stats and game scores for the 2021–2025 regular seasons, from nflverse (github.com/nflverse/nflverse-data).
- **Simulated:** a 12-team PPR league built on those stats, with made-up owners, an 18-round snake draft each season, weekly lineups (10 starters, 8 bench), weekly waivers and free agency, trades, a 14-week regular season and playoffs in weeks 15–17.
- Fantasy points are not stored. Queries calculate them from WEEKLY_STATS using the league's scoring type, and the calculated scores match every stored matchup score.
