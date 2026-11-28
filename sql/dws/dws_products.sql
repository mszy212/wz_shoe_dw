-- 删除数据

delete from wz_dws_product_day;

--插入数据

INSERT INTO wz_dws_product_day
SELECT
    sku_id,
    MAX(shoe_type),        -- 同款只有一个品类名，MAX 挑出来
    sale_date AS stat_date,    -- 源列 AS 目标名
    SUM(quantity),
    SUM(amount),
    SUM(gross_profit)
FROM wz_dwd_sales
GROUP BY sku_id, sale_date;
COMMIT;

SELECT (SELECT SUM(sales_qty) FROM wz_dws_product_day)
     , (SELECT SUM(quantity) FROM wz_dwd_sales); 
