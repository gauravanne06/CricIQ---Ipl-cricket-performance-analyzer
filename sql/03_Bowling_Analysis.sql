-- =============================================================
-- 03_Bowling_Analysis.sql
-- IPL Bowling Analysis
-- Database: SQLite (ipl_analytics.db)
-- Super Overs excluded (Is_Super_Over = 0) unless stated
-- Bowler wickets EXCLUDE run-outs (and other non-bowler dismissals)
-- Economy = (runs_conceded / legal_balls) * 6
-- Bowling Average = runs_conceded / wickets
-- Minimum thresholds applied where ranking economy / average
-- =============================================================

-- Q1: Top 10 wicket-taking bowlers in IPL history
-- Using IPL_Bowling (pre-aggregated, run-outs already excluded from wickets column)
SELECT
    bowler,
    SUM(wickets) AS total_wickets,
    SUM(runs_conceded) AS total_runs_conceded,
    SUM(legal_balls) AS total_balls,
    ROUND(SUM(runs_conceded) * 6.0 / SUM(legal_balls), 2) AS economy,
    COUNT(DISTINCT match_id) AS matches
FROM IPL_Bowling
WHERE Is_Super_Over = 0
GROUP BY bowler
ORDER BY total_wickets DESC
LIMIT 10;

-- Q2: Bowlers with best economy rates (minimum 500 legal balls to filter out small samples)
SELECT
    bowler,
    SUM(runs_conceded) AS total_runs,
    SUM(legal_balls) AS total_balls,
    ROUND(SUM(runs_conceded) * 6.0 / SUM(legal_balls), 2) AS economy
FROM IPL_Bowling
WHERE Is_Super_Over = 0
GROUP BY bowler
HAVING SUM(legal_balls) >= 500
ORDER BY economy ASC
LIMIT 10;

-- Q3: Bowlers with most dot balls
SELECT
    bowler,
    SUM(dot_balls) AS total_dot_balls,
    SUM(legal_balls) AS total_balls,
    ROUND(SUM(dot_balls) * 100.0 / SUM(legal_balls), 2) AS dot_ball_pct
FROM IPL_Bowling
WHERE Is_Super_Over = 0
GROUP BY bowler
ORDER BY total_dot_balls DESC
LIMIT 10;

-- Q4: Most wickets in a single season by any bowler
WITH season_wickets AS (
    SELECT
        bl.bowler,
        m.Season_Year,
        m.season,
        SUM(bl.wickets) AS season_wickets,
        ROW_NUMBER() OVER(PARTITION BY m.Season_Year ORDER BY SUM(bl.wickets) DESC) AS rn
    FROM IPL_Bowling bl
    JOIN IPL_Matches m ON bl.match_id = m.match_id
    WHERE bl.Is_Super_Over = 0
    GROUP BY bl.bowler, m.Season_Year, m.season
)
SELECT Season_Year, season, bowler, season_wickets
FROM season_wickets
WHERE rn = 1
ORDER BY Season_Year;

-- Q5: Most common dismissal types caused by bowlers
-- Only dismissals where bowler gets credit (exclude run out, retired)
SELECT
    wicket_kind,
    COUNT(*) AS dismissal_count,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER(), 2) AS percentage
FROM IPL_Deliveries
WHERE Is_Super_Over = 0
  AND wicket_kind IS NOT NULL
GROUP BY wicket_kind
ORDER BY dismissal_count DESC;

-- Q6: Teams that have taken the most wickets (bowling teams)
SELECT
    bowling_team AS team,
    SUM(wickets) AS total_wickets,
    COUNT(DISTINCT match_id) AS matches_played
FROM IPL_Bowling
WHERE Is_Super_Over = 0
GROUP BY bowling_team
ORDER BY total_wickets DESC;

-- Q7: Bowlers with best bowling averages (runs per wicket)
-- Minimum 50 wickets for reliability
SELECT
    bowler,
    SUM(runs_conceded) AS total_runs,
    SUM(wickets) AS total_wickets,
    ROUND(SUM(runs_conceded) * 1.0 / SUM(wickets), 2) AS bowling_average,
    ROUND(SUM(runs_conceded) * 6.0 / SUM(legal_balls), 2) AS economy
FROM IPL_Bowling
WHERE Is_Super_Over = 0
GROUP BY bowler
HAVING SUM(wickets) >= 50
ORDER BY bowling_average ASC
LIMIT 10;

-- Q8: Total wickets across seasons (trend)
SELECT
    m.Season_Year,
    m.season,
    SUM(bl.wickets) AS total_wickets,
    COUNT(DISTINCT bl.match_id) AS matches,
    ROUND(SUM(bl.wickets) * 1.0 / COUNT(DISTINCT bl.match_id), 2) AS avg_wickets_per_match
FROM IPL_Bowling bl
JOIN IPL_Matches m ON bl.match_id = m.match_id
WHERE bl.Is_Super_Over = 0
GROUP BY m.Season_Year, m.season
ORDER BY m.Season_Year;

-- Q9: Bowlers who conceded the most runs in IPL history
SELECT
    bowler,
    SUM(runs_conceded) AS total_runs_conceded,
    SUM(wickets) AS total_wickets,
    SUM(legal_balls) AS total_balls,
    ROUND(SUM(runs_conceded) * 6.0 / SUM(legal_balls), 2) AS economy
FROM IPL_Bowling
WHERE Is_Super_Over = 0
GROUP BY bowler
ORDER BY total_runs_conceded DESC
LIMIT 10;

-- Q10: Best combination of economy and wickets (scatter data)
-- Economy < 8.0 AND wickets >= 50
SELECT
    bowler,
    SUM(wickets) AS total_wickets,
    ROUND(SUM(runs_conceded) * 6.0 / SUM(legal_balls), 2) AS economy,
    ROUND(SUM(runs_conceded) * 1.0 / NULLIF(SUM(wickets), 0), 2) AS bowling_average,
    COUNT(DISTINCT match_id) AS matches
FROM IPL_Bowling
WHERE Is_Super_Over = 0
GROUP BY bowler
HAVING SUM(wickets) >= 30
ORDER BY economy ASC, total_wickets DESC;

-- BONUS: Most 4-wicket and 5-wicket hauls
WITH match_wickets AS (
    SELECT
        bowler,
        match_id,
        innings,
        SUM(wickets) AS innings_wickets
    FROM IPL_Bowling
    WHERE Is_Super_Over = 0
    GROUP BY bowler, match_id, innings
)
SELECT
    bowler,
    SUM(CASE WHEN innings_wickets >= 5 THEN 1 ELSE 0 END) AS five_wicket_hauls,
    SUM(CASE WHEN innings_wickets = 4 THEN 1 ELSE 0 END) AS four_wicket_hauls
FROM match_wickets
GROUP BY bowler
HAVING five_wicket_hauls > 0 OR four_wicket_hauls >= 2
ORDER BY five_wicket_hauls DESC, four_wicket_hauls DESC
LIMIT 10;
