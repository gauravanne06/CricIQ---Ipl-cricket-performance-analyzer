-- =============================================================
-- 04_Team_Performance.sql
-- IPL Team Performance Analysis
-- Database: SQLite (ipl_analytics.db)
-- Super Overs excluded (Is_Super_Over = 0) unless stated
-- =============================================================

-- Q1: Most successful IPL team based on total wins
SELECT
    winner AS team,
    COUNT(*) AS total_wins
FROM IPL_Matches
WHERE winner IS NOT NULL
GROUP BY winner
ORDER BY total_wins DESC;

-- Q2: Teams with highest winning percentage
-- Wins / (matches played where team was involved)
WITH team_matches AS (
    SELECT team1 AS team, match_id FROM IPL_Matches
    UNION ALL
    SELECT team2 AS team, match_id FROM IPL_Matches
),
team_wins AS (
    SELECT winner AS team, COUNT(*) AS wins
    FROM IPL_Matches
    WHERE winner IS NOT NULL
    GROUP BY winner
),
team_total AS (
    SELECT team, COUNT(*) AS total_matches
    FROM team_matches
    GROUP BY team
)
SELECT
    tt.team,
    tt.total_matches,
    COALESCE(tw.wins, 0) AS wins,
    ROUND(COALESCE(tw.wins, 0) * 100.0 / tt.total_matches, 2) AS win_percentage
FROM team_total tt
LEFT JOIN team_wins tw ON tt.team = tw.team
ORDER BY win_percentage DESC;

-- Q3: Teams that scored the highest total runs (batting)
SELECT
    batting_team AS team,
    SUM(total_runs) AS total_runs_scored,
    COUNT(DISTINCT match_id) AS innings_played,
    ROUND(SUM(total_runs) * 1.0 / COUNT(DISTINCT match_id), 2) AS avg_runs_per_innings
FROM IPL_Team_Innings
WHERE Is_Super_Over = 0
GROUP BY batting_team
ORDER BY total_runs_scored DESC;

-- Q4: Teams that have taken the most wickets (bowling)
SELECT
    bowling_team AS team,
    SUM(wickets) AS total_wickets,
    COUNT(DISTINCT match_id) AS matches
FROM IPL_Bowling
WHERE Is_Super_Over = 0
GROUP BY bowling_team
ORDER BY total_wickets DESC;

-- Q5: Season-wise performance for each team (wins per season)
WITH team_matches AS (
    SELECT team1 AS team, match_id, Season_Year FROM IPL_Matches
    UNION ALL
    SELECT team2 AS team, match_id, Season_Year FROM IPL_Matches
),
team_wins AS (
    SELECT winner AS team, Season_Year, COUNT(*) AS wins
    FROM IPL_Matches
    WHERE winner IS NOT NULL
    GROUP BY winner, Season_Year
),
team_season_played AS (
    SELECT team, Season_Year, COUNT(*) AS matches_played
    FROM team_matches
    GROUP BY team, Season_Year
)
SELECT
    tsp.team,
    tsp.Season_Year,
    tsp.matches_played,
    COALESCE(tw.wins, 0) AS wins
FROM team_season_played tsp
LEFT JOIN team_wins tw ON tsp.team = tw.team AND tsp.Season_Year = tw.Season_Year
ORDER BY tsp.team, tsp.Season_Year;

-- Q6: Teams that perform better while chasing (batting 2nd)
-- A team 'chases successfully' when they bat in innings 2 and win
WITH chasing_results AS (
    SELECT
        m.match_id,
        m.Season_Year,
        ti.batting_team AS chasing_team,
        CASE WHEN m.winner = ti.batting_team THEN 1 ELSE 0 END AS chase_win
    FROM IPL_Matches m
    JOIN IPL_Team_Innings ti ON m.match_id = ti.match_id
    WHERE ti.innings = 2
      AND ti.Is_Super_Over = 0
      AND m.winner IS NOT NULL
      AND m.Match_Outcome_Type != 'Tie (Super Over)'
)
SELECT
    chasing_team AS team,
    COUNT(*) AS chasing_matches,
    SUM(chase_win) AS chases_won,
    ROUND(SUM(chase_win) * 100.0 / COUNT(*), 2) AS chase_win_pct
FROM chasing_results
GROUP BY chasing_team
ORDER BY chase_win_pct DESC;

-- Q7: Teams that perform better while batting first
WITH batting_first_results AS (
    SELECT
        m.match_id,
        m.Season_Year,
        ti.batting_team AS batting_first_team,
        CASE WHEN m.winner = ti.batting_team THEN 1 ELSE 0 END AS defend_win
    FROM IPL_Matches m
    JOIN IPL_Team_Innings ti ON m.match_id = ti.match_id
    WHERE ti.innings = 1
      AND ti.Is_Super_Over = 0
      AND m.winner IS NOT NULL
      AND m.Match_Outcome_Type != 'Tie (Super Over)'
)
SELECT
    batting_first_team AS team,
    COUNT(*) AS bat_first_matches,
    SUM(defend_win) AS defended_wins,
    ROUND(SUM(defend_win) * 100.0 / COUNT(*), 2) AS defend_win_pct
FROM batting_first_results
GROUP BY batting_first_team
ORDER BY defend_win_pct DESC;

-- Q8: Highest team total recorded by each franchise
SELECT
    batting_team AS team,
    MAX(total_runs) AS highest_innings_total
FROM IPL_Team_Innings
WHERE Is_Super_Over = 0
GROUP BY batting_team
ORDER BY highest_innings_total DESC;

-- Q9: Head-to-head records between all team pairs
-- For each ordered (team_a, team_b) pair, count wins for team_a
WITH all_matches AS (
    SELECT
        CASE WHEN team1 < team2 THEN team1 ELSE team2 END AS team_a,
        CASE WHEN team1 < team2 THEN team2 ELSE team1 END AS team_b,
        team1,
        team2,
        winner
    FROM IPL_Matches
    WHERE winner IS NOT NULL
)
SELECT
    team_a,
    team_b,
    SUM(CASE WHEN winner = team_a THEN 1 ELSE 0 END) AS team_a_wins,
    SUM(CASE WHEN winner = team_b THEN 1 ELSE 0 END) AS team_b_wins,
    COUNT(*) AS total_matches
FROM all_matches
GROUP BY team_a, team_b
HAVING total_matches >= 3
ORDER BY total_matches DESC;

-- Q10: Most consistent teams — coefficient of variation of wins across seasons
-- Lower CV = more consistent
WITH team_season_wins AS (
    SELECT
        winner AS team,
        Season_Year,
        COUNT(*) AS wins
    FROM IPL_Matches
    WHERE winner IS NOT NULL
    GROUP BY winner, Season_Year
),
team_stats AS (
    SELECT
        team,
        COUNT(*) AS seasons_played,
        ROUND(AVG(wins), 2) AS avg_wins,
        ROUND(
            (SUM(wins * wins) - COUNT(*) * AVG(wins) * AVG(wins)) / NULLIF(COUNT(*) - 1, 0),
            4
        ) AS variance
    FROM team_season_wins
    GROUP BY team
    HAVING seasons_played >= 5
)
SELECT
    team,
    seasons_played,
    avg_wins,
    ROUND(SQRT(variance), 4) AS std_dev,
    ROUND(SQRT(variance) / NULLIF(avg_wins, 0) * 100, 2) AS cv_pct
FROM team_stats
ORDER BY cv_pct ASC;

-- BONUS: Title winners by season
SELECT
    m.Season_Year,
    m.season,
    m.winner AS champion,
    m.match_id
FROM IPL_Matches m
WHERE m.match_id IN (
    SELECT MAX(match_id) FROM IPL_Matches GROUP BY Season_Year
)
ORDER BY m.Season_Year;
