        -- =============================================================
-- W2-1  ODS 层建仓脚本（达梦 DM8）
-- 实例：DMSERVER    端口：5236    执行用户：SYSDBA
-- 说明：ODS 是贴源层，字段全部 VARCHAR，原样落地，不做任何清洗
-- 用途：可重复执行的建仓脚本，W4 上 GitHub 时作为「建仓证据」
-- =============================================================
-- 建表前先查
SELECT TABLE_NAME FROM DBA_TABLES WHERE OWNER='WZ_SHOE' AND TABLE_NAME='WZ_ODS_SALES';
-- -------------------------------------------------------------
-- 第 1 步：建模式（达梦里「用户 = 模式」）
-- 注意：密码必须用双引号；把 <YOUR_PASSWORD> 换成你自己的密码（勿提交真实密码）
-- -------------------------------------------------------------
CREATE USER IF NOT EXISTS WZ_SHOE IDENTIFIED BY "<YOUR_PASSWORD>";
GRANT DBA TO WZ_SHOE;

-- -------------------------------------------------------------
-- 第 2 步：五张 ODS 表
-- 全部 VARCHAR —— 先把货卸下来，清洗留给 DWD 层
-- -------------------------------------------------------------

-- 2.1 销售明细（源：fact_sales.csv，43883 行）
CREATE TABLE IF NOT EXISTS WZ_SHOE.WZ_ODS_SALES (
    SALE_ID     VARCHAR(20) PRIMARY KEY,
    SALE_DATE   VARCHAR(20),
    STORE_ID    VARCHAR(10),
    SKU_ID      VARCHAR(10),
    QUANTITY    VARCHAR(10),
    UNIT_PRICE  VARCHAR(20),
    AMOUNT      VARCHAR(20)
);

-- 2.2 退货明细（源：fact_return.csv，442 行）
CREATE TABLE IF NOT EXISTS WZ_SHOE.WZ_ODS_RETURN (
    SALE_ID      VARCHAR(20),
    RETURN_QTY   VARCHAR(10),
    RETURN_DATE  VARCHAR(20)
);

-- 2.3 进货明细（源：fact_purchase.csv，5759 行）
CREATE TABLE  IF NOT EXISTS WZ_SHOE.WZ_ODS_PURCHASE (
    PURCHASE_ID    VARCHAR(20) PRIMARY KEY,
    PURCHASE_DATE  VARCHAR(20),
    STORE_ID       VARCHAR(10),
    SKU_ID         VARCHAR(10),
    PURCHASE_QTY   VARCHAR(10),
    UNIT_COST      VARCHAR(20)
);

-- 2.4 门店维度（源：shoe_store.csv，4 行）
CREATE TABLE IF NOT EXISTS WZ_SHOE.WZ_ODS_STORE (
    STORE_ID    VARCHAR(10) PRIMARY KEY,
    STORE_NAME  VARCHAR(100)
);

-- 2.5 商品维度（源：shoe_product.csv，60 行）
CREATE TABLE IF NOT EXISTS WZ_SHOE.WZ_ODS_PRODUCT (
    SKU_ID      VARCHAR(10) PRIMARY KEY,
    SKU_NAME    VARCHAR(100),
    SHOE_TYPE   VARCHAR(50),
    COST_PRICE  VARCHAR(20),
    RATE        VARCHAR(20),
    LIST_PRICE  VARCHAR(20)
);

-- -------------------------------------------------------------
-- 第 3 步：验收（应返回 5 张表）
-- -------------------------------------------------------------
SELECT TABLE_NAME FROM DBA_TABLES WHERE OWNER = 'WZ_SHOE';

-- 注意：如果重跑本脚本，第 1 步会报「用户已存在」——忽略即可；
-- 第 2 步会报「表已存在」——先 DROP TABLE 再建，或直接跳过。



