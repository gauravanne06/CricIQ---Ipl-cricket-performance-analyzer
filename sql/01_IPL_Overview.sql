-- =============================================================
-- 01_IPL_Overview.sql
-- IPL Overview & General Analysis
-- Database: SQLite (ipl_analytics.db)
-- Super Overs excluded from all analyses unless stated
-- =============================================================

-- Q1: Total matches played across all IPL seasons (KPI)
SELECT COUNT(*) AS total_matches
FROM IPL_Matches;

-- Q2: Total runs per season (top seasons by runs)
SELECT
    m.Season_Year,
    m.season,
    SUM(ti.total_runs) AS total_runs
FROM IPL_Team_Innings ti
JOIN IPL_Matches m ON ti.match_id = m.match_id
WHERE ti.Is_Super_Over = 0
GROUP BY m.Season_Year, m.season
ORDER BY m.Season_Year;

-- Q3: Teams with most match wins in IPL history
SELECT
    winner AS team,
    COUNT(*) AS total_wins
FROM IPL_Matches
WHERE winner IS NOT NULL
GROUP BY winner
ORDER BY total_wins DESC;

-- Q4: Venues with highest number of matches hosted
SELECT
    venue,
    city,
    COUNT(*) AS matches_hosted
FROM IPL_Matches
GROUP BY venue, city
ORDER BY matches_hosted DESC
LIMIT 15;

-- Q5: Distribution of toss decisions (Batting vs Bowling)
SELECT
    toss_decision,
    COUNT(*) AS count,
    ROUND(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM IPL_Matches), 2) AS percentage
FROM IPL_Matches
GROUP BY toss_decision;

-- Q6: Number of matches per season (trend)
SELECT
    Season_Year,
    season,
    COUNT(*) AS matches_played
FROM IPL_Matches
GROUP BY Season_Year, season
ORDER BY Season_Year;

-- Q7: Most common match result types
SELECT
    Match_Outcome_Type,
    COUNT(*) AS count,
    ROUND(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM IPL_Matches), 2) AS percentage
FROM IPL_Matches
GROUP BY Match_Outcome_Type
ORDER BY count DESC;

-- Q8: Season with highest average runs per match
WITH season_runs AS (
    SELECT
        m.Season_Year,
        m.season,
        m.match_id,
        SUM(ti.total_runs) AS match_total_runs
    FROM IPL_Team_Innings ti
    JOIN IPL_Matches m ON ti.match_id = m.match_id
    WHERE ti.Is_Super_Over = 0
    GROUP BY m.Season_Year, m.season, m.match_id
)
SELECT
    Season_Year,
    season,
    COUNT(match_id) AS matches,
    SUM(match_total_runs) AS total_runs,
    ROUND(SUM(match_total_runs) * 1.0 / COUNT(match_id), 2) AS avg_runs_per_match
FROM season_runs
GROUP BY Season_Year, season
ORDER BY Season_Year;

-- Additional KPIs
-- Total sixes in IPL history
SELECT SUM(six) AS total_sixes FROM IPL_Deliveries WHERE Is_Super_Over = 0;

-- Total fours in IPL history
SELECT SUM(four) AS total_fours FROM IPL_Deliveries WHERE Is_Super_Over = 0;

-- Total wickets in IPL history (bowler wickets only, exclude run-outs)
SELECT SUM(bowler_wickets) AS total_wickets
FROM IPL_Deliveries
WHERE Is_Super_Over = 0;

-- Player of the Match frequency (most awarded)
SELECT
    player_of_match,
    COUNT(*) AS potm_count
FROM IPL_Matches
WHERE player_of_match IS NOT NULL
GROUP BY player_of_match
ORDER BY potm_count DESC
LIMIT 10;

-- Toss winner wins match? (toss advantage analysis)
SELECT
    CASE WHEN toss_winner = winner THEN 'Toss Winner Won' ELSE 'Toss Winner Lost' END AS outcome,
    COUNT(*) AS count,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER(), 2) AS pct
FROM IPL_Matches
WHERE winner IS NOT NULL
GROUP BY outcome;
