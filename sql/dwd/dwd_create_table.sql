-- 切换模式 
SET SCHEMA WZ_SHOE;

-- 创建 wz_dwd_sales 表
CREATE TABLE IF NOT EXISTS wz_dwd_sales (
    sales_id INT PRIMARY KEY,
    sale_date DATE,
    store_id INT,
    sku_id INT,
    store_name VARCHAR(50),
    shoe_type VARCHAR(50),
    quantity INT,
    unit_price DECIMAL(10, 2),
    amount DECIMAL(10, 2),
    cost_price DECIMAL(10, 2),
    list_price DECIMAL(10, 2),
    gross_profit DECIMAL(10, 2)
);

-- 创建 wz_dwd_return 表
CREATE TABLE IF NOT EXISTS wz_dwd_return (
    sale_id INT ,
    return_quantity INT,
    return_date DATE
);

-- 创建 wz_dwd_purchase 表
create table if not exists wz_dwd_purchase (
    purchase_id INT PRIMARY KEY,
    purchase_date DATE,
    store_id INT,
    sku_id INT,
    puchase_qty INT,
    unit_cost DECIMAL(10, 2)
);
