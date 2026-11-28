SET SCHEMA WZ_SHOE;
TRUNCATE TABLE wz_dwd_return;--清空数据表


INSERT into wz_dwd_return
select
    cast(sale_id as int) as sale_id,
    cast(return_qty as int) as return_quantity,
    cast(return_date as date) as return_date
from wz_ods_return;
COMMIT;

select COUNT(*) from WZ_DWD_RETURN;