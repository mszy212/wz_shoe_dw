TRUNCATE TABLE wz_dws_store; --删除数据

INSERT INTO wz_dws_store
SELECT
    store_id,
    MAX(store_name),            
    sale_date,
    SUM(quantity),
    SUM(amount),
    SUM(gross_profit)
FROM wz_dwd_sales
GROUP BY store_id, sale_date; 
COMMIT;


select COUNT(*) from WZ_dws_store;

/*SELECT (SELECT SUM(sales_qty) FROM wz_dws_store)
     , (SELECT SUM(quantity) FROM wz_dwd_sales);        -- 必须相等
SELECT (SELECT SUM(sales_qty) FROM wz_dws_product_day)
     , (SELECT SUM(quantity) FROM wz_dwd_sales);        -- 必须相等
SELECT (SELECT SUM(return_qty) FROM wz_dws_return_day)
     , (SELECT SUM(return_quantity) FROM wz_dwd_return); -- 必须相等*/
