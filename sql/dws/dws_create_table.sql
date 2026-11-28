-- 创建 wz_dws_store 表
CREATE TABLE IF NOT EXISTS wz_dws_store (
    store_id INT ,
    store_name VARCHAR(50),
    stat_date DATE,  -- 统计日期
    sales_qty INT,
    sales_amount DECIMAL(10, 2), 
    gross_profit DECIMAL(10, 2), -- 毛利润
    primary key (store_id, stat_date) --联合主键
);
-- 创建 wz_dws_product_day 表

CREATE TABLE IF NOT EXISTS wz_dws_product_day (
    sku_id INT ,
    shoe_type VARCHAR(50),
    stat_date DATE,
    sales_qty INT,
    sales_amount DECIMAL(12, 2),
    gross_profit DECIMAL(12, 2),  -- 毛利润
    primary key (sku_id, stat_date)
);


-- 创建 wz_dws_return_day 表

CREATE TABLE IF NOT EXISTS wz_dws_return_day (
    stat_date DATE,
    return_cnt INT,
    return_qty INT,
    primary key (stat_date)
);

