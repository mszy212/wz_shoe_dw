-- 销售明细关联商品信息（来源字段共 13 列，两个 SKU_ID 均保留）
SET SCHEMA WZ_SHOE;

TRUNCATE TABLE wz_dwd_return;
-- 然后才是 INSERT INTO ... SELECT

insert INTO wz_dwd_sales
SELECT
    cast(s.sale_id as int) as sale_id,
    cast(s.sale_date as date) as sale_date,
    cast(s.store_id as int) as store_id,
    cast(s.sku_id as int) as sku_id,
    st.store_name,
    p.shoe_type,
    cast(s.quantity as int) as quantity,
    cast(s.unit_price as decimal(10,2)) as unit_price,
    cast(s.amount as decimal(10,2)) as amount,
    cast(p.cost_price as decimal(10,2)) as cost_price,
    cast(p.list_price as decimal(10,2)) as list_price,
    cast(s.amount as decimal(10,2)) - 
    cast(p.cost_price as decimal(10,2)) *
    cast(s.quantity as int) as gross_profit
    FROM wz_ods_sales s 
    LEFT JOIN wz_ods_store st
    ON s.store_id = st.store_id
    LEFT JOIN wz_ods_product  p
    ON s.sku_id = p.sku_id;
commit;

SELECT COUNT(*) from WZ_DWD_SALES;
SELECT COUNT(*) FROM wz_dwd_sales WHERE store_name IS NULL OR shoe_type IS NULL; 
SELECT * FROM wz_dwd_sales WHERE sales_id = 1;   