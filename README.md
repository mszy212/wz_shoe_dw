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

## FineBI 可视化看板

数据经 ADS 层落地后，用 FineBI 6.0（个人版）连达梦做三张图。原则：**每张图回答一个业务问题，结论先行**。

### ① 门店销售额排名

![门店销售额排名](docs/03_门店销售额排名.png)

**业务问题**：哪家店卖得最多？
**结论**：五马街店 18,267,148.68 居首；四家店都在 1800 万量级，差距不大。
**实现**：SQL 数据集 `SELECT * FROM WZ_SHOE.WZ_ADS_STORE_RANK`，横轴 sales_amount、纵轴 store_name。

### ② 月度销售趋势 + 退货趋势

![月度趋势与退货](docs/02_月度趋势与退货.png)

**业务问题**：销售走势如何？退货集中在哪个月？
**结论**：2025-07 是销售峰值月（大促），同月退货量也是全年最高；2027-01 已无销售，只剩 10 件跨月退货——这正是数仓层专门补「纯退货月」行的原因。
**实现**：两个组件共读 `WZ_ADS_MONTH_SALES`，趋势图按 stat_month 排序，退货图看 return_qty。

### ③ 每店销售额 TOP3 商品

![门店 TOP3 商品](docs/01_门店TOP3商品.png)

**业务问题**：每家店卖得最好的 3 个商品是什么？
**结论**：四家店各 3 根柱、按销售额降序；如万象城店第 2 名 681,607.37。口径是「商品在该店的总销售额 SUM」，不是单笔最大金额（MAX 的坑见踩坑手册第 11 条）。
**实现**：`WZ_ADS_STORE_TOP3_PRODUCT`，纵轴 store_name + rank_in_store，横轴 sales_amount；rank_in_store 关掉「区间分组设置」，否则排名显示成「分组1/3/5」。

**技术要点**：FineBI 用抽取模式，源表变化后要对数据集做「单表更新」才会刷新；字段结构变化要删数据集重建。详见 [FineBI 可视化踩坑手册](outputs/踩坑手册-FineBI可视化.md) 和 [指标口径表](outputs/指标口径表.md)。

## 踩坑记录

完整排查过程见[达梦数仓踩坑手册](outputs/踩坑手册-达梦数仓.md)和[FineBI 可视化踩坑手册](outputs/踩坑手册-FineBI可视化.md)；指标口径见[指标口径表](outputs/指标口径表.md)；阶段任务卡见 [`outputs/`](outputs/)。

- `IF NOT EXISTS` 只跳过已存在的表，不更新主键或字段；请查实际表结构。
- 手动提交模式下，未结束的事务可能持锁，导致其他会话执行 DDL 时超时（`-6407`）。
- `INSERT ... SELECT` 按位置填入目标列。显式写出目标列清单，并逐项核对顺序。
- 汇总粒度要和目标主键对齐。例如按「门店 + 日期 + 店名」分组时，同店同日若有多种店名，可能产生主键相同的多行。

## FineReport 经营看板（FVS）

FineBI 三张图之外，用 FineReport 11.5 又做了一版经营看板，把三块内容整合到一张深色大屏。

![FineReport 经营看板](docs/04_FineReport经营看板.png)

**三块内容**：

1. **月度退货趋势**（柱形图）——按 `stat_month` 看退货量，峰值 2026-07 共 47 件。
2. **月度销售额趋势**（折线图）——Y 轴自定义最小值 0，消除销售额不可能为负的刻度；峰值 2025-07 为 3,530,109.18。
3. **每店 TOP3 商品**（表格）——四家店各 3 个 SKU，按店铺内排名展示，销售额口径为该商品在该店的总销售额 SUM。

**数据源**：三块均只读 ADS 层 `WZ_ADS_STORE_RANK` / `WZ_ADS_MONTH_SALES` / `WZ_ADS_STORE_TOP3_PRODUCT`，与 FineBI 版共用同一套指标口径，见[指标口径表](outputs/指标口径表.md)。

**报告文件**（源文件已归档到本仓库 `dashboards/`，可直接导入 FineReport 复现）：

- `wz_shoe/store_rank.cpt` —— 门店排名，第一名整行标红、千分位两位小数
- `wz_shoe/month_sales.cpt` —— 两张趋势图，Y 轴从 0 起
- `wz_shoe/store_top3.cpt` —— TOP3 明细，SKU 在 SQL 层用 `'sku' || SKU_ID` 拼前缀
- `dashboards/wz_pro.fvs` —— 经营分析大屏（优化版，替换早期的 `wz_dashboard.fvs`）

**本版优化点**（对比初版，均已实测生效）：

| 项 | 优化前 | 优化后 | 目的 |
|---|---|---|---|
| 图表区高度 | 254 px | 296 px | 数据区更宽松，刻度不挤 |
| 表格位置/高度 | y=478 / 596 px | y=520 / 548 px | 消除底部大片空白 |
| 表格列宽 | 四列等宽 | 店名 6400800 / 排名 2000000 / SKU 3200000 / 销售额 4000000（EMU） | 按内容量重新分配 |

**没做成的一项**：折线图 Y 轴想加千分位（`4000000` → `4,000,000`），改 `.chart` 里的 `Format` 无效——Y 轴节点上 `commonValueFormat="true"` 会强制走通用数值格式，把自定义 `Format` 覆盖掉。这一项必须在设计器界面「坐标轴 → 数值格式」里改，XML 层改不动。如实留在此处，避免下次重复踩。

FVS 本质是 zip 包（`store.json` + 各组件 `.chart`/`.ec` XML），以上改动直接在包内改数值后重新打包完成，未经过设计器 GUI。

**已知局限**：FVS 为收费模块，本机未授权，预览右下角有"未注册功能"水印；购买授权后自动消失。

**踩坑过程**：见[FineReport 可视化踩坑手册](outputs/踩坑手册-FineReport可视化.md)。
