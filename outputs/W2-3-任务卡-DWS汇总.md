# W2-3 任务卡：DWS 汇总层

> 前情：ODS（卸货）→ DWD（精装宽表，已收官）→ **DWS（快捷菜单）** → ADS（最终答案）  
> DWS 是什么：把 DWD 按「谁 × 哪天」提前 GROUP BY 好的汇总表。以后做报表、看板直接查 DWS，不用每次对着 43883 行明细现算。

## 分层纪律（本关最重要的一句话）

**DWS 只准从 DWD 算，不许偷懒直接从 ODS 算。**  
ODS 是全字符串毛坯，DWD 才是类型正确、维度齐全的成品。跨层取数 = 白修 DWD 了。

## 第一步：建三张 DWS 表（自己写 DDL）

文件存到 `sql/w2_03_dws.sql`，开头照旧 `SET SCHEMA WZ_SHOE;`

**① wz_dws_store_day —— 门店 × 日期汇总··**

| 列            | 类型            | 说明                |
| ------------ | ------------- | ----------------- |
| store_id     | INT           |                   |
| store_name   | VARCHAR(50)   | DWD 里现成的，不用再 JOIN |
| stat_date    | DATE          |                   |
| sales_qty    | INT           | 卖出双数              |
| sales_amount | DECIMAL(12,2) | 销售额               |
| gross_profit | DECIMAL(12,2) | 毛利合计              |

**② wz_dws_product_day —— 商品 × 日期汇总**

列：sku_id INT / shoe_type VARCHAR / stat_date DATE / sales_qty INT / sales_amount DECIMAL(12,2) / gross_profit DECIMAL(12,2)

**③ wz_dws_return_day —— 退货 × 日期汇总**

| 列          | 类型   | 说明                |
| ---------- | ---- | ----------------- |
| stat_date  | DATE |                   |
| return_cnt | INT  | 当天退货**单数**（COUNT） |
| return_qty | INT  | 当天退货**双数**（SUM）   |

## 第二步：灌数（每张都是 TRUNCATE + INSERT SELECT）

伪代码骨架，别照抄：

```sql
-- 伪代码
INSERT INTO wz_dws_store_day
SELECT
    store_id,
    store_name,
    sale_date,                          -- 这三列就是「分组键」
    SUM(CAST(quantity AS INT)),         -- 聚合列：SUM / COUNT
    SUM(CAST(amount AS DECIMAL(12,2))),
    SUM(CAST(gross_profit AS DECIMAL(12,2)))
FROM wz_dwd_sales
GROUP BY store_id, store_name, sale_date;
COMMIT;
```

return 那张的伪代码：`COUNT(*)` 数单数、`SUM(return_quantity)` 数双数，GROUP BY 只有 return_date 一列。

## 第三步：验收 —— 守恒三查（DWS 的独门验法）

汇总前后**总量必须守恒**，一条都不许丢：

```sql
-- 双数守恒：DWS 各店加起来 = DWD 总数
SELECT (SELECT SUM(sales_qty) FROM wz_dws_store_day)
     , (SELECT SUM(CAST(quantity AS INT)) FROM wz_dwd_sales);

-- 金额守恒（应相等）
SELECT (SELECT SUM(sales_amount) FROM wz_dws_store_day)
     , (SELECT SUM(CAST(amount AS DECIMAL(12,2))) FROM wz_dwd_sales);

-- 商品维度也一样守恒
SELECT (SELECT SUM(sales_qty) FROM wz_dws_product_day)
     , (SELECT SUM(CAST(quantity AS INT)) FROM wz_dwd_sales);
```

再用 `SELECT * ... WHERE stat_date = 某天 AND store_id = 某店` 抽一行，手算对一遍。

## 坑预告（都是会真踩的）

1. **GROUP BY 漏列**：SELECT 里的非聚合列（store_id、store_name、sale_date）必须全部出现在 GROUP BY 里，少一个直接报错 -2111 一类
2. **手动提交**：INSERT 后忘 COMMIT，新窗口查是 0 行
3. **CAST 时机**：DWD 里类型已经是 INT/DECIMAL 了，DWS 里 SUM 可以不 CAST——但明确写上也不算错，看你手感
4. **守恒不等**：多半是 GROUP BY 漏了维度（某列没进分组键，被聚合吃掉了）

## 收官问答（老规矩）

- 费曼 1 题 + 面试 3 问，通关后盖 W2-3 的章 → 进 ADS 指标层（TOP N、排名、窗口函数，你 PySpark f4 写过的那套 SQL 版）
