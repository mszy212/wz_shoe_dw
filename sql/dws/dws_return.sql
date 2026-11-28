--ɾ������
delete from wz_dws_return_day;

-- ��������
insert into wz_dws_return_day
select
    return_date as stat_date,
    count(*) as return_cnt,
    sum(return_quantity) as return_qty
from WZ_DWD_RETURN
group by return_date;

commit;

-- 验证
SELECT (SELECT SUM(sales_qty) FROM wz_dws_product_day)
     , (SELECT SUM(quantity) FROM wz_dwd_sales);