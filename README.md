# 温州鞋服销售数据仓库（达梦 DM8）

一套跑在达梦 DM8 上的电商数仓：**造数 → ODS 贴源 → DWD 明细宽表 → DWS 汇总 → ADS 指标层**。
数据为仿真生成的温州 4 家鞋店 2025-01 至 2026-12 销售、退货、进货记录，埋了空值、毒价、重复、闭店、大促、跨月退货等真实业务场景。

## 项目规模

| 层 | 表 | 行数 |
|---|---|---|
| 源数据 | fact_sales / fact_return / fact_purchase / shoe_store / shoe_product | 43883 / 442 / 5759 / 4 / 60 |
| ODS | WZ_ODS_*（全 VARCHAR 贴源） | 同上 |
| DWD | WZ_DWD_SALES（双 JOIN 宽表 + 现算毛利）/ RETURN / PURCHASE | 43883 / 442 / 5759 |
| DWS | WZ_DWS_STORE_DAY / PRODUCT_DAY / RETURN_DAY | 店×日 / 款×日 / 日 |
| ADS | WZ_ADS_STORE_RANK / TOP3_PRODUCT / MONTH_SALES | 4 / 12 / 月份数 |

## 本地运行（clone 后从头跑通）

### 前置条件

- Python 3.x（仅标准库，无需 pip install）
- 达梦 DM8 已安装，实例 DMSERVER 监听 5236，dmserver / dmfldr 在 PATH 里

### 第 1 步：生成数据

```bash
python gen_shoe_data.py    # 生成 5 张源 csv，固定 seed=42 可复现
python gen_purchase.py     # 读销售表生成进货表
```

### 第 2 步：建库建表

用达梦管理工具依次执行（都在 `sql/` 下，按文件开头注释的顺序）：

```
sql/ods/ods_create_table.sql    -- 建模式 WZ_SHOE + 5 张 ODS 表
sql/dwd/dwd_create_table.sql
sql/dws/dws_create_table.sql
sql/ads/wz_ads_create_table.sql
```

执行 `ods_create_table.sql` 前，把 `<YOUR_PASSWORD>` 换成你自己的达梦密码。

### 第 3 步：装载 ODS

```bash
# 把 <YOUR_PASSWORD> 换成你的密码，或直接把 dmfldr 加进 PATH
load_all.bat        # Windows：内部用 %~dp0 定位，cd 到仓库根再跑
# load_all.sh       # Linux/macOS
```

装载顺序固定：store → product → sales → return → purchase（维度先于事实）。
日志写在 `logs/`（已被 .gitignore 忽略）。

### 第 4 步：逐层灌数

按 `sql/dwd/` → `sql/dws/` → `sql/ads/` 顺序执行每个 .sql 文件。
每个文件结构统一：`TRUNCATE` 清场 → `INSERT INTO ... SELECT` → `COMMIT` → 验收查询。

### 第 5 步：验收

```sql
-- 行数对账
SELECT COUNT(*) FROM WZ_SHOE.WZ_DWD_SALES;          -- 43883
SELECT COUNT(*) FROM WZ_SHOE.WZ_DWD_RETURN;         -- 442
SELECT COUNT(*) FROM WZ_SHOE.WZ_DWD_PURCHASE;       -- 5759

-- 维度完整性（必须 0）
SELECT COUNT(*) FROM WZ_SHOE.WZ_DWD_SALES
WHERE STORE_NAME IS NULL OR SHOE_TYPE IS NULL;

-- 毛利自洽
SELECT SUM(AMOUNT - QUANTITY * COST_PRICE - GROSS_PROFIT) FROM WZ_SHOE.WZ_DWD_SALES;  -- 0

-- 汇总守恒（DWS 与 DWD 总量相等）
SELECT (SELECT SUM(SALES_QTY) FROM WZ_SHOE.WZ_DWS_STORE_DAY),
       (SELECT SUM(QUANTITY)  FROM WZ_SHOE.WZ_DWD_SALES);   -- 两个数相等
```

## 设计要点

1. **ODS 全 VARCHAR**：贴源层不清洗。容得下脏数据，字段名和 csv 一一对应。
2. **DWD 转类型 + JOIN 维度**：CAST 成 INT/DECIMAL/DATE，LEFT JOIN 门店表带店名、商品表带品类和成本，毛利现算 `amount - quantity × cost_price`。
3. **LEFT JOIN 而非 INNER**：关联不上也保留销售行，维度字段留 NULL，一查就知道哪条数据脏。
4. **DWS 按"谁 × 哪天"聚合**：分组键与主键严格对齐，属性列用 MAX 聚合。
5. **幂等灌数**：所有 INSERT 前先 TRUNCATE，跑一百遍结果一样。
6. **跨月退货**：退货可能发生在销售之后的下月，ADS 月度表单独补"纯退货月"行（见 `sql/ads/wz_ads_mouth_trend.sql`）。

## 磁盘路径说明

所有脚本用**相对路径**（`%~dp0` / `$(dirname "$0")`），clone 到任何目录都能跑。
`sql/fldr/*.ctl` 中的 `INFILE 'xxx.csv'` 相对于装载脚本的工作目录。

## 已知局限

- 达梦是商业数据库，本机没有 DM8 的话无法跑通全链路；造数脚本可独立运行。
- SQL 文件用 UTF-8 编码；若用达梦管理工具直接打开出现中文注释乱码，改用"复制粘贴"方式，或把文件另存为 GBK。
- 数据为仿真，非真实业务数据。

## 踩坑记录

完整排查过程见[达梦数仓踩坑手册](outputs/踩坑手册-达梦数仓.md)和[FineBI 可视化踩坑手册](outputs/踩坑手册-FineBI可视化.md)；指标口径见[指标口径表](outputs/指标口径表.md)；阶段任务卡见 [`outputs/`](outputs/)。

- `IF NOT EXISTS` 只跳过已存在的表，不更新主键或字段；请查实际表结构。
- 手动提交模式下，未结束的事务可能持锁，导致其他会话执行 DDL 时超时（`-6407`）。
- `INSERT ... SELECT` 按位置填入目标列。显式写出目标列清单，并逐项核对顺序。
- 汇总粒度要和目标主键对齐。例如按「门店 + 日期 + 店名」分组时，同店同日若有多种店名，可能产生主键相同的多行。
