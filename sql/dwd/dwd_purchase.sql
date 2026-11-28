-- 清空数据表 wz_dwd_purchase
delete from wz_dwd_purchase;

-- 插入数据
insert into wz_dwd_purchase
select
    cast(purchase_id as int),
    cast(purchase_date as date),
    cast(store_id as int),
    cast(sku_id as int),
    cast(purchase_qty as int),
    cast(unit_cost as decimal(10, 2))
from wz_ods_purchase;

--提交
commit;

select count(*) FROM wz_dwd_purchase;
