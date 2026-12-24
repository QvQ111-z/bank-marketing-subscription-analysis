-- 1. 各字段 unknown 数量与占比
--    结果按占比降序，占比高的字段在主结论中单独披露、不参与对比
SELECT
	'customer.job' AS 字段,
	SUM( CASE WHEN job = 'unknown' THEN 1 ELSE 0 END ) AS unknown数量,
	COUNT(*) AS 总样本,
	ROUND( SUM( CASE WHEN job = 'unknown' THEN 1 ELSE 0 END ) / COUNT(*) * 100, 2 ) AS 占比 
FROM customer
UNION ALL
SELECT
	'customer.marital',
	SUM( CASE WHEN marital = 'unknown' THEN 1 ELSE 0 END ),
	COUNT(*),
	ROUND( SUM( CASE WHEN marital = 'unknown' THEN 1 ELSE 0 END ) / COUNT(*) * 100, 2 ) 
FROM customer
UNION ALL
SELECT
	'customer.education',
	SUM( CASE WHEN education = 'unknown' THEN 1 ELSE 0 END ),
	COUNT(*),
	ROUND( SUM( CASE WHEN education = 'unknown' THEN 1 ELSE 0 END ) / COUNT(*) * 100, 2 ) 
FROM customer
UNION ALL
SELECT
	'customer.default',
	SUM( CASE WHEN `default` = 'unknown' THEN 1 ELSE 0 END ),
	COUNT(*),
	ROUND( SUM( CASE WHEN `default` = 'unknown' THEN 1 ELSE 0 END ) / COUNT(*) * 100, 2 ) 
FROM customer
UNION ALL
SELECT
	'customer.housing',
	SUM( CASE WHEN housing = 'unknown' THEN 1 ELSE 0 END ),
	COUNT(*),
	ROUND( SUM( CASE WHEN housing = 'unknown' THEN 1 ELSE 0 END ) / COUNT(*) * 100, 2 ) 
FROM customer
UNION ALL
SELECT
	'customer.loan',
	SUM( CASE WHEN loan = 'unknown' THEN 1 ELSE 0 END ),
	COUNT(*),
	ROUND( SUM( CASE WHEN loan = 'unknown' THEN 1 ELSE 0 END ) / COUNT(*) * 100, 2 ) 
FROM customer
UNION ALL
SELECT
	'contact_log.contact',
	SUM( CASE WHEN contact = 'unknown' THEN 1 ELSE 0 END ),
	COUNT(*),
	ROUND( SUM( CASE WHEN contact = 'unknown' THEN 1 ELSE 0 END ) / COUNT(*) * 100, 2 ) 
FROM contact_log
UNION ALL
SELECT
	'contact_log.poutcome',
	SUM( CASE WHEN poutcome = 'unknown' THEN 1 ELSE 0 END ),
	COUNT(*),
	ROUND( SUM( CASE WHEN poutcome = 'unknown' THEN 1 ELSE 0 END ) / COUNT(*) * 100, 2 ) 
FROM contact_log 
ORDER BY 占比 DESC;
-- 2. 字段矛盾检查：本次活动前联系次数为 0，但上次结果不是 nonexistent
SELECT
	COUNT(*) AS 矛盾记录数 
FROM contact_log 
WHERE previous = 0 AND poutcome <> 'nonexistent';
-- 2.1 矛盾记录按上次结果的分布
SELECT
	poutcome AS 上次结果,
	COUNT(*) AS 记录数 
FROM contact_log 
WHERE previous = 0 AND poutcome <> 'nonexistent' 
GROUP BY poutcome 
ORDER BY 记录数 DESC;

-- 2.2 反向矛盾：上次联系次数大于 0，但上次结果却是 nonexistent
SELECT
	COUNT(*) AS 反向矛盾记录数
FROM contact_log
WHERE previous > 0 AND poutcome = 'nonexistent';

-- 2.3 其他口径检查：campaign=0、pdays=999 与 previous 的搭配
SELECT 'campaign=0（有联系记录却记0次）' AS 检查项, COUNT(*) AS 记录数
FROM contact_log WHERE campaign = 0
UNION ALL
SELECT 'pdays=999', COUNT(*) FROM contact_log WHERE pdays = 999
UNION ALL
SELECT 'previous=0 但 pdays<>999', COUNT(*) FROM contact_log
WHERE previous = 0 AND pdays <> 999
UNION ALL
SELECT 'previous>0 但 pdays=999', COUNT(*) FROM contact_log
WHERE previous > 0 AND pdays = 999;

-- 3. 目标列 subscribe 取值分布，正常应只有1和0
SELECT
	subscribe AS 是否认购,
	COUNT(*) AS 人数 
FROM customer 
GROUP BY subscribe 
ORDER BY subscribe;
