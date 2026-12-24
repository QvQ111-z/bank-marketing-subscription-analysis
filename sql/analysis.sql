-- 1.整体情况
SELECT
	COUNT(*) AS 总客户数,
	SUM( CASE WHEN subscribe = 1 THEN 1 ELSE 0 END ) AS 认购人数,
	ROUND( SUM( CASE WHEN subscribe = 1 THEN 1 ELSE 0 END )/ COUNT(*)* 100, 2 ) AS 认购率 
FROM customer;

-- 2.分析
-- 假设 1：客户财务压力影响认购意愿
-- 观察房贷、个人贷款、违约记录等负债相关字段与认购率的关系。
-- 假设 2：营销触达方式和时机影响转化
-- 本次联系次数过多，可能说明客户反复被打扰，转化下降。分析哪个月份、哪个星期联系，转化不同；
-- 假设 3：历史互动结果预示本次转化
-- 上次营销成功的客户，本身有信任基础，本次认购率应更高；上次失败 / 没联系过的更低。

-- 假设 4：宏观环境影响理财购买意愿
-- 观察市场利率、消费者信心指数与认购率的样本内关系。

-- 3.1 客户负债，违约对认购影响
WITH base AS(
	SELECT ROUND(SUM(CASE WHEN subscribe=1 THEN 1 ELSE 0 END)/COUNT(*)*100,2) 
	AS base_rate FROM customer
)
SELECT
	c.housing AS 房贷,c.loan AS 个人贷款,
	COUNT(*) AS 客户数,
	SUM(CASE WHEN c.subscribe=1 THEN 1 ELSE 0 END) AS 认购人数,
	ROUND(SUM(CASE WHEN c.subscribe=1 THEN 1 ELSE 0 END)/COUNT(*)*100,2) AS 认购率,
	ROUND(SUM(CASE WHEN c.subscribe=1 THEN 1 ELSE 0 END)/COUNT(*)*100-base.base_rate,2) AS 认购率差值
FROM customer c
CROSS JOIN base
WHERE c.housing IN ('yes', 'no')
AND c.loan IN ('yes', 'no')
GROUP BY c.housing,c.loan,base.base_rate
HAVING 客户数>=50
ORDER BY 认购率 DESC;

-- 为unknown的是小部分
SELECT
	CASE WHEN c.housing = 'unknown' THEN '房贷未知' ELSE '房贷已知' END AS 房贷信息,
	COUNT(*) AS 客户数,
	ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2) AS 占比
FROM customer c
GROUP BY 房贷信息;

SELECT
	CASE WHEN c.loan = 'unknown' THEN '贷款未知' ELSE '贷款已知' END AS 贷款信息,
	COUNT(*) AS 客户数,
	ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2) AS 占比
FROM customer c
GROUP BY 贷款信息;

-- 客户违约记录
-- 违约记录单维度示例
SELECT
	c.`default` AS 违约记录,
  COUNT(*) AS 客户数,
	SUM(CASE WHEN c.subscribe = 1 THEN 1 ELSE 0 END) AS 认购人数,
  ROUND(SUM(CASE WHEN c.subscribe = 1 THEN 1 ELSE 0 END) / COUNT(*) * 100,2) AS 认购率
FROM customer c
WHERE c.`default` IN ('yes', 'no', 'unknown')
GROUP BY c.`default`
HAVING 客户数 >= 50
ORDER BY 认购率 DESC;

-- 从其他维度看违约认购率
-- 职业
SELECT c.job AS `职业`,
       SUM(CASE WHEN c.`default` = 'no'  THEN 1 ELSE 0 END) AS `无违约人数`,
       ROUND(AVG(CASE WHEN c.`default` = 'no'  THEN c.subscribe END) * 100, 2) AS `无违约认购率`,
       SUM(CASE WHEN c.`default` = 'yes' THEN 1 ELSE 0 END) AS `有违约人数`,
       ROUND(AVG(CASE WHEN c.`default` = 'yes' THEN c.subscribe END) * 100, 2) AS `有违约认购率`
FROM customer c
GROUP BY c.job
ORDER BY `有违约认购率`;

-- 月份
SELECT ct.month AS `联系月份`,
       SUM(CASE WHEN c.`default` = 'no'  THEN 1 ELSE 0 END) AS `无违约人数`,
       ROUND(AVG(CASE WHEN c.`default` = 'no'  THEN c.subscribe END) * 100, 2) AS `无违约认购率`,
       SUM(CASE WHEN c.`default` = 'yes' THEN 1 ELSE 0 END) AS `有违约人数`,
       ROUND(AVG(CASE WHEN c.`default` = 'yes' THEN c.subscribe END) * 100, 2) AS `有违约认购率`
FROM customer c
JOIN contact_log ct ON c.record_id = ct.record_id
GROUP BY ct.month
ORDER BY `有违约认购率`;

-- 年龄
SELECT CASE
         WHEN c.age <= 25 THEN '25岁及以下'
         WHEN c.age <= 35 THEN '26-35'
         WHEN c.age <= 45 THEN '36-45'
         WHEN c.age <= 55 THEN '46-55'
         ELSE '56岁及以上'
       END AS `年龄`,
       SUM(CASE WHEN c.`default` = 'no'  THEN 1 ELSE 0 END) AS `无违约人数`,
       ROUND(AVG(CASE WHEN c.`default` = 'no'  THEN c.subscribe END) * 100, 2) AS `无违约认购率`,
       SUM(CASE WHEN c.`default` = 'yes' THEN 1 ELSE 0 END) AS `有违约人数`,
       ROUND(AVG(CASE WHEN c.`default` = 'yes' THEN c.subscribe END) * 100, 2) AS `有违约认购率`
FROM customer c
GROUP BY `年龄`
ORDER BY `有违约认购率`;

-- 联系次数
SELECT CASE
         WHEN ct.campaign = 0 THEN '0次(异常)'
         WHEN ct.campaign = 1 THEN '1次'
         WHEN ct.campaign BETWEEN 2 AND 5  THEN '2-5次'
         WHEN ct.campaign BETWEEN 6 AND 10 THEN '6-10次'
         ELSE '11次及以上'
       END AS `联系次数`,
       SUM(CASE WHEN c.`default` = 'no'  THEN 1 ELSE 0 END) AS `无违约人数`,
       ROUND(AVG(CASE WHEN c.`default` = 'no'  THEN c.subscribe END) * 100, 2) AS `无违约认购率`,
       SUM(CASE WHEN c.`default` = 'yes' THEN 1 ELSE 0 END) AS `有违约人数`,
       ROUND(AVG(CASE WHEN c.`default` = 'yes' THEN c.subscribe END) * 100, 2) AS `有违约认购率`
FROM customer c
JOIN contact_log ct ON c.record_id = ct.record_id
GROUP BY `联系次数`
ORDER BY `有违约认购率`;

-- 上次结果
SELECT ct.poutcome AS `分组`,
       SUM(CASE WHEN c.`default` = 'no'  THEN 1 ELSE 0 END) AS `无违约人数`,
       ROUND(AVG(CASE WHEN c.`default` = 'no'  THEN c.subscribe END) * 100, 2) AS `无违约认购率`,
       SUM(CASE WHEN c.`default` = 'yes' THEN 1 ELSE 0 END) AS `有违约人数`,
       ROUND(AVG(CASE WHEN c.`default` = 'yes' THEN c.subscribe END) * 100, 2) AS `有违约认购率`
FROM customer c
JOIN contact_log ct ON c.record_id = ct.record_id
GROUP BY ct.poutcome
ORDER BY `有违约认购率`;

-- 联系间隔
SELECT CASE
         WHEN ct.pdays = 999 THEN '此前未联系过'
         WHEN ct.pdays <= 30  THEN '30天内联系过'
         WHEN ct.pdays BETWEEN 31 AND 180 THEN '31-180天内联系过'
         WHEN ct.pdays BETWEEN 181 AND 360 THEN '181-360天内联系过'
         WHEN ct.pdays BETWEEN 361 AND 1000 THEN '361-1000天内联系过'
         ELSE '1000天以上联系过'
       END AS `联系间隔`,
       SUM(CASE WHEN c.`default` = 'no'  THEN 1 ELSE 0 END) AS `无违约人数`,
       ROUND(AVG(CASE WHEN c.`default` = 'no'  THEN c.subscribe END) * 100, 2) AS `无违约认购率`,
       SUM(CASE WHEN c.`default` = 'yes' THEN 1 ELSE 0 END) AS `有违约人数`,
       ROUND(AVG(CASE WHEN c.`default` = 'yes' THEN c.subscribe END) * 100, 2) AS `有违约认购率`
FROM customer c
JOIN contact_log ct ON c.record_id = ct.record_id
GROUP BY `联系间隔`
ORDER BY `有违约认购率`;
-- 交叉排查职业、月份、上次结果、联系间隔、利率后，同组内违约yes的认购率均高于无违约，未发现这些维度的分组混淆；但违约yes组约半数集中在56岁以上、约八成集中在联系11次及以上群体，与高龄、多次跟进群体存在结构叠加。结合该组样本量小，高认购率不认定为违约标签本身的效应，按不稳定分组处理，不据此定向营销。

-- 市场利率
SELECT 
CASE 
		WHEN m.lending_rate3m<1.5 THEN '低利率(<1.5)'
		WHEN m.lending_rate3m<4.0 THEN '中利率([1.5,4.0))'
		ELSE '高利率(>=4.0)'
	END AS 利率,
       SUM(CASE WHEN c.`default` = 'no' THEN 1 ELSE 0 END) AS `无违约人数`,
       ROUND(AVG(CASE WHEN c.`default` = 'no' THEN c.subscribe END) * 100, 2) AS `无违约认购率`,
       SUM(CASE WHEN c.`default` = 'yes' THEN 1 ELSE 0 END) AS `有违约人数`,
       ROUND(AVG(CASE WHEN c.`default` = 'yes' THEN c.subscribe END) * 100, 2) AS `有违约认购率`
FROM customer c
JOIN macro m ON c.record_id=m.record_id
GROUP BY 利率
ORDER BY `有违约认购率`;


-- 3.2 职业认购率
WITH base AS(
	SELECT ROUND(SUM(CASE WHEN subscribe=1 THEN 1 ELSE 0 END)/COUNT(*)*100,2) AS base_rate
	FROM customer
)
SELECT
	c.job AS 职业,
	COUNT(*) AS 客户数,
	SUM(CASE WHEN subscribe=1 THEN 1 ELSE 0 END) AS 认购人数,
	ROUND(SUM(CASE WHEN subscribe=1 THEN 1 ELSE 0 END)/COUNT(*)*100,2) AS 认购率,
	ROUND(SUM(CASE WHEN subscribe=1 THEN 1 ELSE 0 END)/COUNT(*)*100-base.base_rate,2) AS 认购率差值,
	RANK() OVER (ORDER BY ROUND(SUM(CASE WHEN subscribe=1 THEN 1 ELSE 0 END)/COUNT(*)*100,2) DESC) AS 排名
FROM customer c
CROSS JOIN base
GROUP BY c.job,base.base_rate
HAVING 客户数>=50
ORDER BY 认购率 DESC;

-- 3.3 年龄段认购率
WITH base AS(
	SELECT ROUND(SUM(CASE WHEN subscribe=1 THEN 1 ELSE 0 END)/COUNT(*)*100,2) AS base_rate
	FROM customer
)
SELECT
	CASE
		WHEN age<=25 THEN '25岁及以下'
		WHEN age<=35 THEN '26-35'
		WHEN age<=45 THEN '36-45'
		WHEN age<=55 THEN '46-55'
		ELSE '56岁及以上'
	END AS 年龄段,
	COUNT(*) AS 客户数,
	SUM(CASE WHEN subscribe=1 THEN 1 ELSE 0 END) AS 认购人数,
	ROUND(SUM(CASE WHEN subscribe=1 THEN 1 ELSE 0 END)/COUNT(*)*100,2) AS 认购率,
	ROUND(SUM(CASE WHEN subscribe=1 THEN 1 ELSE 0 END)/COUNT(*)*100-base.base_rate,2) AS 认购率差值
FROM customer c
CROSS JOIN base
GROUP BY 年龄段,base.base_rate
HAVING 客户数>=50
ORDER BY 认购率 DESC;


-- 3.4 联系渠道影响
WITH base AS(
	SELECT ROUND(SUM(CASE WHEN subscribe=1 THEN 1 ELSE 0 END)/COUNT(*)*100,2) AS base_rate
	FROM customer
)
SELECT
	cl.contact AS 联系渠道,
	COUNT(*) AS 客户数,
	SUM(CASE WHEN c.subscribe=1 THEN 1 ELSE 0 END) AS 认购人数,
	ROUND(SUM(CASE WHEN c.subscribe=1 THEN 1 ELSE 0 END)/COUNT(*)*100,2) AS 认购率,
	ROUND(SUM(CASE WHEN c.subscribe=1 THEN 1 ELSE 0 END)/COUNT(*)*100-base.base_rate,2) AS 认购率差值
FROM contact_log cl
JOIN customer c ON c.record_id =cl.record_id
CROSS JOIN base
GROUP BY cl.contact,base.base_rate
HAVING 客户数>=50
ORDER BY 认购率 DESC;

-- 3.5 联系月份影响
WITH base AS(
	SELECT ROUND(SUM(CASE WHEN subscribe=1 THEN 1 ELSE 0 END)/COUNT(*)*100,2) AS base_rate
	FROM customer
)
SELECT
	cl.`month` AS 联系月份,
	COUNT(*) AS 客户数,
	SUM(CASE WHEN c.subscribe=1 THEN 1 ELSE 0 END) AS 认购人数,
	ROUND(SUM(CASE WHEN c.subscribe=1 THEN 1 ELSE 0 END)/COUNT(*)*100,2) AS 认购率,
	ROUND(SUM(CASE WHEN c.subscribe=1 THEN 1 ELSE 0 END)/COUNT(*)*100-base.base_rate,2) AS 认购率差值
FROM contact_log cl
JOIN customer c ON c.record_id =cl.record_id
CROSS JOIN base
GROUP BY cl.`month`,base.base_rate
HAVING 客户数>=50
ORDER BY FIELD(cl.`month`, 'jan', 'feb', 'mar', 'apr', 'may', 'jun',
'jul', 'aug', 'sep', 'oct', 'nov', 'dec');

-- 3.6 本次联系次数分档
WITH base AS(
	SELECT ROUND(SUM(CASE WHEN subscribe=1 THEN 1 ELSE 0 END)/COUNT(*)*100,2) AS base_rate
	FROM customer
)
SELECT
	CASE 
		WHEN cl.campaign =0 THEN '0次(异常)'
		WHEN cl.campaign =1 THEN '1次'
		WHEN cl.campaign <=5 THEN '2-5次'
		WHEN cl.campaign <=10 THEN '6-10次'
		ELSE '11次及以上'
	END AS 联系次数,
	COUNT(*) AS 客户数,
	SUM(CASE WHEN c.subscribe=1 THEN 1 ELSE 0 END) AS 认购人数,
	ROUND(SUM(CASE WHEN c.subscribe=1 THEN 1 ELSE 0 END)/COUNT(*)*100,2) AS 认购率,
	ROUND(SUM(CASE WHEN c.subscribe=1 THEN 1 ELSE 0 END)/COUNT(*)*100-base.base_rate,2) AS 认购率差值
FROM contact_log cl
JOIN customer c ON c.record_id =cl.record_id
CROSS JOIN base
GROUP BY 联系次数,base.base_rate
HAVING 客户数>=50
ORDER BY CASE 联系次数
	WHEN '0次(异常)' THEN 1
	WHEN '1次' THEN 2
	WHEN '2-5次' THEN 3
	WHEN '6-10次' THEN 4
	ELSE 5 END;

-- 3.7 上次联系结果，上次成功了这次的成功率相对其他用户可能更高
-- 清洗规则：previous=0 只允许 poutcome='nonexistent'；previous>0 只保留 success/failure。
CREATE OR REPLACE VIEW clean_contact AS
SELECT * FROM contact_log
WHERE (previous=0 AND poutcome = 'nonexistent')
   OR (previous>0 AND poutcome IN ('success','failure'));

WITH base AS(
	SELECT ROUND(SUM(CASE WHEN c.subscribe=1 THEN 1 ELSE 0 END)/COUNT(*)*100,2) AS base_rate
	FROM customer c
	JOIN clean_contact ct ON c.record_id = ct.record_id
)
SELECT
	ct.poutcome AS 上次联系结果,
	COUNT(*) AS 客户数,
	SUM(CASE WHEN c.subscribe=1 THEN 1 ELSE 0 END) AS 认购人数,
	ROUND(SUM(CASE WHEN c.subscribe=1 THEN 1 ELSE 0 END)/COUNT(*)*100,2) AS 认购率,
	ROUND(SUM(CASE WHEN c.subscribe=1 THEN 1 ELSE 0 END)/COUNT(*)*100-base.base_rate,2) AS 认购率差值
FROM customer c
JOIN clean_contact ct ON c.record_id =ct.record_id
CROSS JOIN base
GROUP BY ct.poutcome,base.base_rate
HAVING 客户数>=50
ORDER BY 认购率 DESC;

-- 3.8 与上次联系间隔
WITH base AS(
	SELECT ROUND(SUM(CASE WHEN c.subscribe=1 THEN 1 ELSE 0 END)/COUNT(*)*100,2) AS base_rate
	FROM customer c
	JOIN clean_contact ct ON c.record_id = ct.record_id
	WHERE NOT (ct.previous>0 AND ct.pdays=999)
)
SELECT
	CASE 
		WHEN ct.previous=0 AND ct.poutcome='nonexistent' THEN '此前未联系'
		WHEN ct.previous>0 AND ct.pdays<=30 THEN '30天内联系过'
		WHEN ct.previous>0 AND ct.pdays<=180 THEN '31-180天内联系过'
		WHEN ct.previous>0 AND ct.pdays<=360 THEN '181-360天内联系过'
		WHEN ct.previous>0 AND ct.pdays<=1000 THEN '361-1000天内联系过'
		ELSE'1000天以上联系过'
	END AS 距上次联系天数,
	COUNT(*) AS 客户数,
	SUM(CASE WHEN c.subscribe=1 THEN 1 ELSE 0 END) AS 认购人数,
	ROUND(SUM(CASE WHEN c.subscribe=1 THEN 1 ELSE 0 END)/COUNT(*)*100,2) AS 认购率,
	ROUND(SUM(CASE WHEN c.subscribe=1 THEN 1 ELSE 0 END)/COUNT(*)*100-base.base_rate,2) AS 认购率差值
FROM customer c
JOIN clean_contact ct ON c.record_id =ct.record_id
CROSS JOIN base
WHERE NOT (ct.previous>0 AND ct.pdays=999)
GROUP BY 距上次联系天数,base.base_rate
HAVING 客户数>=50
ORDER BY CASE 距上次联系天数
	WHEN '此前未联系' THEN 1
	WHEN '30天内联系过' THEN 2
	WHEN '31-180天内联系过' THEN 3
	WHEN '181-360天内联系过' THEN 4
	WHEN '361-1000天内联系过' THEN 5
	ELSE 6
END;
-- 3.9 利率影响

WITH base AS(
	SELECT ROUND(SUM(CASE WHEN subscribe=1 THEN 1 ELSE 0 END)/COUNT(*)*100,2) AS base_rate
	FROM customer
)
SELECT
	CASE 
		WHEN m.lending_rate3m<1.5 THEN '低利率(<1.5)'
		WHEN m.lending_rate3m<4.0 THEN '中利率([1.5,4.0))'
		ELSE '高利率(>=4.0)'
	END AS 利率,
	COUNT(*) AS 客户数,
	SUM(CASE WHEN c.subscribe=1 THEN 1 ELSE 0 END) AS 认购人数 ,
	ROUND(SUM(CASE WHEN c.subscribe=1 THEN 1 ELSE 0 END)/COUNT(*)*100,2) AS 认购率,
	ROUND(SUM(CASE WHEN c.subscribe=1 THEN 1 ELSE 0 END)/COUNT(*)*100-base.base_rate,2) AS 认购率差值
FROM customer c
JOIN macro m ON c.record_id =m.record_id
CROSS JOIN base
GROUP BY 利率,base.base_rate
HAVING 客户数>=50
ORDER BY 认购率 DESC;

-- 利率与联系月份
SELECT
    cl.`month` AS 联系月份,
    COUNT(*) AS 客户数,
    SUM(CASE WHEN c.subscribe = 1 THEN 1 ELSE 0 END) AS 认购人数,
    ROUND(SUM(CASE WHEN c.subscribe = 1 THEN 1 ELSE 0 END) / COUNT(*) * 100, 2) AS 认购率,
    ROUND(AVG(m.lending_rate3m), 2) AS 平均市场利率
FROM contact_log cl
JOIN customer c ON c.record_id = cl.record_id
JOIN macro m ON c.record_id = m.record_id
GROUP BY cl.`month`
ORDER BY FIELD(cl.`month`, 'jan', 'feb', 'mar', 'apr', 'may', 'jun',
               'jul', 'aug', 'sep', 'oct', 'nov', 'dec');

-- 3.10 消费者信心指数影响
WITH base AS(
	SELECT ROUND(SUM(CASE WHEN subscribe=1 THEN 1 ELSE 0 END)/COUNT(*)*100,2) AS base_rate
	FROM customer
)
SELECT
	CASE 
		WHEN m.cons_conf_index<-40 THEN '信心偏低(<-40)'
		WHEN m.cons_conf_index<-30 THEN '信心中等([-40,-30))'
		ELSE '信心偏高(>=-30)'
	END AS 消费者信心指数,
	COUNT(*) AS 客户数,
	SUM(CASE WHEN c.subscribe=1 THEN 1 ELSE 0 END) AS 认购人数 ,
	ROUND(SUM(CASE WHEN c.subscribe=1 THEN 1 ELSE 0 END)/COUNT(*)*100,2) AS 认购率,
	ROUND(SUM(CASE WHEN c.subscribe=1 THEN 1 ELSE 0 END)/COUNT(*)*100-base.base_rate,2) AS 认购率差值
FROM customer c
JOIN macro m ON c.record_id =m.record_id
CROSS JOIN base
GROUP BY 消费者信心指数,base.base_rate
HAVING 客户数>=50
ORDER BY 认购率 DESC;

-- 4. 交叉分组（分层看两个维度，不是模型里的交叉验证）
-- 4.1 职业与上次联系结果
SELECT 
	c.job AS 职业,
	ct.poutcome AS 上次联系结果,
	COUNT(*) AS 客户数,
	SUM(CASE WHEN c.subscribe=1 THEN 1 ELSE 0 END) AS 认购人数 ,
	ROUND(SUM(CASE WHEN c.subscribe=1 THEN 1 ELSE 0 END)/COUNT(*)*100,2) AS 认购率
FROM customer c
JOIN clean_contact ct ON c.record_id =ct.record_id
GROUP BY c.job,ct.poutcome
HAVING 客户数>=50
ORDER BY 认购率 DESC;

-- 4.2 个人贷款与联系渠道
SELECT 
	c.loan AS 贷款,
	ct.contact AS 联系渠道,
	COUNT(*) AS 客户数,
	SUM(CASE WHEN c.subscribe=1 THEN 1 ELSE 0 END) AS 认购人数 ,
	ROUND(SUM(CASE WHEN c.subscribe=1 THEN 1 ELSE 0 END)/COUNT(*)*100,2) AS 认购率
FROM customer c
JOIN clean_contact ct ON c.record_id =ct.record_id
WHERE c.loan IN ('yes', 'no')
GROUP BY c.loan,ct.contact
HAVING 客户数>=50
ORDER BY 认购率 DESC;



