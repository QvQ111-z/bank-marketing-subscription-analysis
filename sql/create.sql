-- 客户信息表
CREATE TABLE customer (
    record_id INT PRIMARY KEY,
    age INT,
    job VARCHAR(30),
    marital VARCHAR(20),
    education VARCHAR(30),
    `default` VARCHAR(10),
    housing VARCHAR(10),
    loan VARCHAR(10),
    subscribe VARCHAR(5)
);

-- 营销联系表
CREATE TABLE contact_log (
    record_id INT PRIMARY KEY,
    contact VARCHAR(20),
    month VARCHAR(10),
    day_of_week VARCHAR(10),
    duration INT,
    campaign INT,
    pdays INT,
    previous INT,
    poutcome VARCHAR(20),
    FOREIGN KEY (record_id) REFERENCES customer(record_id)
);

-- 宏观指标表
CREATE TABLE macro (
    record_id INT PRIMARY KEY,
    emp_var_rate DOUBLE,
    cons_price_index DOUBLE,
    cons_conf_index DOUBLE,
    lending_rate3m DOUBLE,
    nr_employed DOUBLE,
    FOREIGN KEY (record_id) REFERENCES customer(record_id)
);

ALTER TABLE train ADD COLUMN record_id INT AUTO_INCREMENT PRIMARY KEY FIRST;

INSERT INTO customer
SELECT record_id, age, job, marital, education, `default`, housing, loan, subscribe
FROM train;

INSERT INTO contact_log
SELECT record_id, contact, month, day_of_week, duration, campaign, pdays, previous, poutcome
FROM train;

INSERT INTO macro
SELECT record_id, emp_var_rate, cons_price_index, cons_conf_index, lending_rate3m, nr_employed
FROM train;