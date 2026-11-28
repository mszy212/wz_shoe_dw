-- 删除数据
TRUNCATE TABLE WZ_ADS_STORE_RANK;

-- 从dws插入数据到ads层 

insert into wz_ads_store_rank
select
    row_number() over(order by sum(sales_amount) desc) as rank_no,
    store_id,
    MAX(store_name) as store_name,
    sum(sales_amount) as sales_amount,
    sum(gross_profit) as gross_profit
from wz_dws_store
GROUP BY store_id;

commit ;


SELECT * FROM WZ_ADS_STORE_RANK;



