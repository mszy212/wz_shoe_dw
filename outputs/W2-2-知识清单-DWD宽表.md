# W2-2 知识清单：DWD 宽表（怕忘完版）

> 2026-11-19 收官。核心一句话：**ODS 是原样卸货的毛坯，DWD 是装修好的精装房——类型转好、维度拼好、毛利算好，以后分析只查这一张表。**

## 1. DDL vs DML：要不要 COMMIT（必背）

| 类型 | 例子 | 提交方式 |
|---|---|---|
| DDL 建库建表 | CREATE / DROP / ALTER | **自动生效**，不用 COMMIT |
| DML 改数据 | INSERT / UPDATE / DELETE | **手动 COMMIT**（手动提交模式下） |

- 手动提交不要改成自动：UPDATE 漏写 WHERE 还有 ROLLBACK 救命的机会。
- 现象：INSERT 后新开窗口查是 0 行 → 八成是没 COMMIT。

## 2. 模式与 schema

- `SET SCHEMA WZ_SHOE;` 放脚本第一行 → 后面裸表名都落在 WZ_SHOE 里，不用写前缀。
- 不带前缀 = 去当前模式找；带前缀 = 点名。跨模式访问才必须带前缀。
- 看表在哪：对象导航 → 模式 → WZ_SHOE → 表（F5 刷新）。别去「用户」里找，那是改密码的地方。
- 兜底查法：`SELECT TABLE_NAME FROM DBA_TABLES WHERE OWNER='WZ_SHOE';`

## 3. 宽表理念（JOIN 不是白 join 的）

- **JOIN 一次，以后查一万次不用再 JOIN**。FineBI / SQL 分析直接吃宽表。
- 三个别名分工（s = 销售单上印着的，st = 门店挂牌，p = 商品档案里查的）：

| 别名 | 来源表 | 出的字段 |
|---|---|---|
| s | wz_ods_sales | sale_id / sale_date / store_id / sku_id / quantity / unit_price / amount |
| st | wz_ods_store | store_name |
| p | wz_ods_product | shoe_type / cost_price / list_price |

- gross_profit 不是抄来的，是**现算**：`amount − quantity × cost_price`（三个都先 CAST）。

## 4. INSERT INTO ... SELECT 三条铁律

1. **列数相等**：DWD 表 12 列，SELECT 正好 12 项。
2. **按位置对应**：第 3 项进第 3 列，顺序错数据就错位。
3. **类型对齐**：ODS 全 VARCHAR → CAST 成 INT / DATE / DECIMAL(10,2)。

## 5. LEFT JOIN vs INNER JOIN

- 用 **LEFT JOIN**：关联不上也保留销售行（维度字段变 NULL），能查 `WHERE store_name IS NULL` 定位。
- INNER JOIN 丢行是**无声的**，行数少了你都不知道丢在哪。
- 验收：行数不丢（43883）+ NULL 检查 = 0 → 说明 JOIN 键干净。

## 6. 验收三连（每次灌数都跑）

```sql
SELECT COUNT(*) FROM wz_dwd_sales;                                                -- 43883
SELECT COUNT(*) FROM wz_dwd_sales WHERE store_name IS NULL OR shoe_type IS NULL;  -- 0
SELECT * FROM wz_dwd_sales WHERE sales_id = 1;                                    -- 亲眼看看
```

## 7. 这次踩过的坑（防再踩）

- [ ] 别名混用：`FROM wz_ods_sales sales s` 两个别名 → 语法错，一张表一个别名。
- [ ] `s.store_name` / `s.cost_price` 张冠李戴 → 店名在 st、成本吊牌在 p。
- [ ] `s.gross_profit` 不存在 → ODS 没毛利列，DWD 现算。
- [ ] 毛利漏乘数量：`amount − cost×cost` ❌ → `amount − quantity×cost` ✓。
- [ ] `deciman` 手滑 → decimal。
- [ ] 表名 dwd 写成 wdw → 建错了 DROP TABLE 重来（DDL 自动生效，删了就没了）。
- [ ] 编辑器颜色不代表对错，红≠错、不红≠对。
- [ ] 打字技巧：先抄 DWD 字段清单一行一个 → 定别名 → 对着填 CAST → 数列数。

## 8. 待办（W2-2 收尾）

- [ ] wz_dwd_return 灌数（验收 442 行）
- [ ] wz_dwd_purchase 灌数（验收 5759 行）
- [ ] 费曼 1 题 + 面试 3 问收官
