-- =============================================================
-- 02_Batting_Analysis.sql
-- IPL Batting Analysis
-- Database: SQLite (ipl_analytics.db)
-- Super Overs excluded (Is_Super_Over = 0) unless stated
-- Strike Rate = (runs / balls_faced) * 100
-- Batting Average = runs / dismissals
-- Minimum thresholds applied where ranking strike rate / average
-- =============================================================

-- Q1: Top 10 run scorers in IPL history
SELECT
    batter,
    SUM(runs) AS total_runs,
    SUM(balls_faced) AS total_balls,
    SUM(fours) AS total_fours,
    SUM(sixes) AS total_sixes,
    COUNT(DISTINCT match_id) AS innings_played
FROM IPL_Batting
WHERE Is_Super_Over = 0
GROUP BY batter
ORDER BY total_runs DESC
LIMIT 10;

-- Q2: Most sixes hit in IPL history
SELECT
    batter,
    SUM(sixes) AS total_sixes
FROM IPL_Batting
WHERE Is_Super_Over = 0
GROUP BY batter
ORDER BY total_sixes DESC
LIMIT 10;

-- Q3: Most fours hit in IPL history
SELECT
    batter,
    SUM(fours) AS total_fours
FROM IPL_Batting
WHERE Is_Super_Over = 0
GROUP BY batter
ORDER BY total_fours DESC
LIMIT 10;

-- Q4: Highest batting strike rates (minimum 500 balls faced for reliability)
SELECT
    batter,
    SUM(runs) AS total_runs,
    SUM(balls_faced) AS total_balls,
    ROUND(SUM(runs) * 100.0 / SUM(balls_faced), 2) AS strike_rate
FROM IPL_Batting
WHERE Is_Super_Over = 0
GROUP BY batter
HAVING SUM(balls_faced) >= 500
ORDER BY strike_rate DESC
LIMIT 10;

-- Q5: Most centuries and half-centuries
-- Centuries: innings where runs >= 100
-- Half-centuries: innings where runs >= 50 and runs < 100
SELECT
    batter,
    SUM(CASE WHEN runs >= 100 THEN 1 ELSE 0 END) AS centuries,
    SUM(CASE WHEN runs >= 50 AND runs < 100 THEN 1 ELSE 0 END) AS half_centuries,
    SUM(CASE WHEN runs >= 100 THEN 1 ELSE 0 END) + SUM(CASE WHEN runs >= 50 AND runs < 100 THEN 1 ELSE 0 END) AS total_fifty_plus
FROM IPL_Batting
WHERE Is_Super_Over = 0
GROUP BY batter
HAVING total_fifty_plus > 0
ORDER BY centuries DESC, half_centuries DESC
LIMIT 15;

-- Q6: Highest individual batting score per season
-- Uses IPL_Batting joined with IPL_Matches for season info
WITH batting_with_season AS (
    SELECT
        b.batter,
        b.runs,
        b.match_id,
        m.Season_Year,
        m.season,
        ROW_NUMBER() OVER(PARTITION BY m.Season_Year ORDER BY b.runs DESC) AS rn
    FROM IPL_Batting b
    JOIN IPL_Matches m ON b.match_id = m.match_id
    WHERE b.Is_Super_Over = 0
)
SELECT
    Season_Year,
    season,
    batter,
    runs AS highest_score
FROM batting_with_season
WHERE rn = 1
ORDER BY Season_Year;

-- Q7: Teams with most total runs across IPL history
SELECT
    batting_team AS team,
    SUM(runs) AS total_runs,
    COUNT(DISTINCT match_id) AS matches_batted
FROM IPL_Batting
WHERE Is_Super_Over = 0
GROUP BY batting_team
ORDER BY total_runs DESC;

-- Q8: Percentage of runs from boundaries (fours and sixes) vs non-boundary
SELECT
    SUM(fours * 4) AS runs_from_fours,
    SUM(sixes * 6) AS runs_from_sixes,
    SUM(fours * 4) + SUM(sixes * 6) AS total_boundary_runs,
    SUM(runs) AS total_runs,
    ROUND((SUM(fours * 4) + SUM(sixes * 6)) * 100.0 / SUM(runs), 2) AS boundary_run_pct,
    ROUND((SUM(runs) - SUM(fours * 4) - SUM(sixes * 6)) * 100.0 / SUM(runs), 2) AS non_boundary_pct
FROM IPL_Batting
WHERE Is_Super_Over = 0;

-- Q9: Most consistent batsmen across seasons (runs per season, top players)
-- Identify top 10 run scorers, then show their per-season runs
WITH top_batters AS (
    SELECT batter, SUM(runs) AS career_runs
    FROM IPL_Batting
    WHERE Is_Super_Over = 0
    GROUP BY batter
    ORDER BY career_runs DESC
    LIMIT 10
),
season_runs AS (
    SELECT
        b.batter,
        m.Season_Year,
        SUM(b.runs) AS season_runs
    FROM IPL_Batting b
    JOIN IPL_Matches m ON b.match_id = m.match_id
    WHERE b.Is_Super_Over = 0
    GROUP BY b.batter, m.Season_Year
)
SELECT sr.batter, sr.Season_Year, sr.season_runs
FROM season_runs sr
JOIN top_batters tb ON sr.batter = tb.batter
ORDER BY sr.batter, sr.Season_Year;

-- Q10: Highest batting averages (minimum 20 dismissals for reliability)
-- Dismissals counted from IPL_Deliveries where player was dismissed
-- Assumption: each IPL_Batting row is one innings; dismissal occurs if runs < balls_faced
-- More precisely: count innings where next batter came in (approximate using deliveries)
-- Using deliveries for accurate dismissal counts
WITH dismissals AS (
    SELECT
        player_out AS batter,
        COUNT(*) AS times_dismissed
    FROM IPL_Deliveries
    WHERE Is_Super_Over = 0
      AND player_out IS NOT NULL
    GROUP BY player_out
),
career_runs AS (
    SELECT
        batter,
        SUM(runs) AS total_runs,
        COUNT(DISTINCT match_id || '-' || innings) AS total_innings
    FROM IPL_Batting
    WHERE Is_Super_Over = 0
    GROUP BY batter
)
SELECT
    cr.batter,
    cr.total_runs,
    cr.total_innings,
    d.times_dismissed,
    ROUND(cr.total_runs * 1.0 / d.times_dismissed, 2) AS batting_average
FROM career_runs cr
JOIN dismissals d ON cr.batter = d.batter
WHERE d.times_dismissed >= 20
ORDER BY batting_average DESC
LIMIT 10;

-- BONUS: Season-wise top batting team (highest team innings total)
WITH team_season_max AS (
    SELECT
        ti.batting_team,
        m.Season_Year,
        MAX(ti.total_runs) AS highest_innings,
        ROW_NUMBER() OVER(PARTITION BY m.Season_Year ORDER BY MAX(ti.total_runs) DESC) AS rn
    FROM IPL_Team_Innings ti
    JOIN IPL_Matches m ON ti.match_id = m.match_id
    WHERE ti.Is_Super_Over = 0
    GROUP BY ti.batting_team, m.Season_Year
)
SELECT Season_Year, batting_team, highest_innings
FROM team_season_max
WHERE rn = 1
ORDER BY Season_Year;
