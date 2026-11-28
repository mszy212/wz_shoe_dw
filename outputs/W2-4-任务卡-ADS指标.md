# W2-4 任务卡：ADS 指标层（数仓最后一层）

> 前三层：ODS 卸货 → DWD 精装 → DWS 汇总 → **ADS 最终答案**
> ADS 的定义：报表/看板/老板要看的**直接结论**，查出来不用再加工，直接贴到 FineBI。
> 数据来源纪律：**ADS 从 DWS / DWD 算，仍然不许碰 ODS。**

## 第一步：建表（存 `sql/w2_04_ads.sql`，开头 SET SCHEMA）

**① wz_ads_store_rank —— 门店销售额总排名**

| 列 | 类型 | 说明 |
|---|---|---|
| rank_no | INT | 名次（窗口函数算） |
| store_id | INT | |
| store_name | VARCHAR(50) | |
| sales_amount | DECIMAL(12,2) | 总销售额 |
| gross_profit | DECIMAL(12,2) | 总毛利 |

主键 `PRIMARY KEY (rank_no)`；数据源 wz_dws_store_day（分组小计再加总，或直接对 DWD 分组——两条路都合法，选一条并说明理由）。

**② wz_ads_top3_product —— 每店销售额 TOP3 商品**

| 列 | 类型 |
|---|---|
| store_id / store_name | INT / VARCHAR(50) |
| rank_in_store | INT（1~3） |
| sku_id / shoe_type | INT / VARCHAR |
| sales_amount | DECIMAL(12,2) |

主键 `PRIMARY KEY (store_id, rank_in_store)`。这是窗口函数主场：
`ROW_NUMBER() OVER (PARTITION BY store_id ORDER BY SUM(amount) DESC)`

**③ wz_ads_month_trend —— 月度销售趋势**

| 列 | 类型 |
|---|---|
| stat_month | VARCHAR(7)，格式 2026-07（从 sale_date 截年月） |
| sales_qty / sales_amount / gross_profit | INT / DECIMAL(12,2) ×2 |
| return_qty | INT（退货双数，来自 wz_dwd_return） |

主键 `PRIMARY KEY (stat_month)`。

## 第二步：灌数（老三样：TRUNCATE → INSERT → COMMIT）

新知识三个，先看再写：

1. **窗口函数在 GROUP BY 之后执行**——所以 OVER 里可以直接写 SUM(amount)，不用套两层
2. **TOP N 必须套一层子查询/CTE**：窗口算出名次后，外层 `WHERE rn <= 3` 过滤（窗口函数不能直接写进 WHERE）
3. **RANK vs DENSE_RANK vs ROW_NUMBER**：并列名次时三种排法不同。你的数据大概率无并列，三者结果一样，但面试要能讲清差别

年月截取达梦写法：`TO_CHAR(sale_date, 'YYYY-MM')`（或 `SUBSTR`，二选一）。

## 第三步：验收（ADS 的验法 = 抽查业务常识）

```sql
-- 1. rank 连续且从 1 开始，行数 = 4
SELECT * FROM wz_ads_store_rank;

-- 2. TOP3 表行数 = 4 店 × 3 = 12，每店 rank 1~3 齐全
SELECT store_id, COUNT(*), MIN(rank_in_store), MAX(rank_in_store)
FROM wz_ads_top3_product GROUP BY store_id;

-- 3. 业务抽查：TOP1 店的销售额 = store_rank 表第一行的值
-- 4. 月度表行数 = 有销售记录的月份数，amount 合计 = 108 万级（和 DWD 总额对）
```

## 第四步：指标口径表（本项目收官交付物之一）

新建 `outputs/指标口径表.md`，把每个 ADS 指标的定义写清楚，格式：

| 指标 | 口径定义 | 数据来源 | 备注 |
|---|---|---|---|
| 销售额 | SUM(amount)，未扣退货 | wz_dwd_sales | 退货单走 return_qty 单独统计 |
| 毛利 | SUM(gross_profit) = amount − qty×cost | DWD 现算 | |
| 退货率 | return_qty / sales_qty | DWD return ÷ sales | |

写口径表的原因：面试必问「你的销售额含不含退货」，有这张表的人直接甩表，没这张表的当场编。

## 坑预告

1. 窗口函数写进 WHERE 直接报错 → 必须套子查询/CTE
2. rank_no 当主键：RANK 有并列会重号 → 你的数据没并列，但要知道这个隐患
3. 老朋友：TRUNCATE、COMMIT、GROUP BY 口径对齐——一个都不能少
4. 月度表用 TO_CHAR 后记得它是字符串，'2026-10' < '2026-7' 这种排序坑不存在（补零了），但 'YYYY-M' 会踩

## 收官

- 费曼 1 题 + 面试 3 问 → 盖 W2-4 章
- 之后：FineBI 接达梦出看板 → GitHub 上传（相对路径四条标准）→ 踩坑手册
