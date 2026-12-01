-- ???????
TRUNCATE table wz_ads_store_top3_product;

-- ????????

insert INTO wz_ads_store_top3_product
select * from(
    select
        store_id,
        max(store_name),
        row_number () over (partition by store_id order by SUM(amount) desc) as rank_in_store,
        sku_id,
        max(shoe_type) as shoe_type,
        SUM(amount) as sales_amount
    from wz_dwd_sales 
    group by store_id, sku_id
) t
where rank_in_store <= 3;

commit;

SELECT * from WZ_ADS_STORE_TOP3_PRODUCT