-- 创建表 查看门店销售额总排名
create table if not exists wz_ads_store_rank (
    rank_no INT, -- 排名
    store_id INT ,
    store_name VARCHAR(50),
    sales_amount DECIMAL(10, 2),
    gross_profit DECIMAL(10, 2), -- 毛利额 计算公式 销售金额 - 数量 × 成本单价（DWD 层现算） 
    primary key (rank_no)
);

-- 创建表  每店销售额 TOP3 商品
create table if not exists wz_ads_store_top3_product (
    store_id INT ,
    store_name VARCHAR(50),
    rank_in_store INT, -- 门店内商品排名
    sku_id INT,
    shoe_type VARCHAR(50),
    sales_amount DECIMAL(10, 2),
    primary key (store_id, rank_in_store)
);

-- 创建表  月度销售趋势
create table if not exists wz_ads_month_sales (
    stat_month varchar(7),
    sales_qty INT,
    sales_amount DECIMAL(10, 2),
    gross_profit DECIMAL(10, 2),
    return_qty INT,
    primary key (stat_month)
);

 