-- 删除数据
Truncate table wz_ads_month_sales;

-- 制作每月销售趋势并插入数据表wz_ads_month_sales

-- 第一步：先只灌销售部分（把第13行整行删掉）
insert into wz_ads_month_sales (stat_month, sales_qty, sales_amount, gross_profit)
select
    to_char(sale_date, 'YYYY-MM') as stat_month,
    sum(quantity) as sales_qty,
    sum(amount) as sales_amount,
    sum(gross_profit) as gross_profit
from wz_dwd_sales
group by to_char(sale_date, 'YYYY-MM');
commit;


-- 第二步：用相关子查询把退货双数补进对应的月份
update wz_ads_month_sales t
set return_qty = (
    select sum(r.return_quantity)
    from wz_dwd_return r
    where to_char(r.return_date, 'YYYY-MM') = t.stat_month
);


-- 先删可能已存在的行，保证可重跑
DELETE FROM wz_ads_month_sales WHERE stat_month = '2027-01';

-- 补进去：销售为 0，退货从退货表取
INSERT INTO wz_ads_month_sales (stat_month, sales_qty, sales_amount, gross_profit, return_qty)
SELECT '2027-01', 0, 0, 0, SUM(return_quantity)
FROM wz_dwd_return
WHERE TO_CHAR(return_date, 'YYYY-MM') = '2027-01';

commit;


-- 守恒：退货双数总额必须相等
select (select sum(return_qty) from wz_ads_month_sales),
       (select sum(return_quantity) from wz_dwd_return);   -- 两边相等