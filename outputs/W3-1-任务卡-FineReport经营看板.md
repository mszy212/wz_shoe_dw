# W3-1 任务卡：FineReport 接达梦 ADS 层做经营看板

> 目标：把已经落地的三张 ADS 表，用 FineReport 11.0 做成一张经营看板。
> 分工：**你自己搭**，我只在卡壳时 review + 报错分析。别照抄完整步骤，卡住先自己查。
> 收尾：费曼 1 题 + 面试 3 问 + GitHub 归档。

---

## 0. 前置确认（已替你验过）

| 项 | 状态 |
|---|---|
| 达梦服务 | ✅ `dmsvc.exe` 在跑，端口 5236 监听中 |
| FineReport | ✅ `D:\叶椿阳\FineReport_11.0\bin\designer.exe` |
| 数据 | ✅ ADS 三张表已灌数验收过（43883 销售 / 442 退货 / 5759 进货） |

---

## 1. 建 JDBC 数据连接（连达梦）

F5 你已经做过 JDBC 连 SQLite，这次只是换数据库。关键差异：

| 配置项 | 值 |
|---|---|
| 驱动 | `dm.jdbc.driver.DmDriver`（达梦 JDBC，FR 默认没有，要手动放进设计器 `WEB-INF/lib` 并重启） |
| URL | `jdbc:dm://127.0.0.1:5236` |
| 账号/密码 | 本机例子库 `SYSDBA / Dameng123`（连接名别叫 dameng_local 那种旧的，之前 FineBI 就踩过名字对不上的坑） |

跨模式取数：SQL 数据集里写全限定名 `SELECT * FROM WZ_SHOE.表名`。

**坑提示**：驱动 jar 找不到 → 去 `D:\达梦\dm8_20260709_x86_win_64.iso` 挂载后的 `drivers/jdbc` 目录找 `DmJdbcDriver*.jar`。测试连接 ≠ 保存，两个按钮都要点（FineBI 那次的老坑）。

---

## 2. 三张报表（每张回答一个业务问题）

### 表 ① 门店经营排名

- **业务问题**：哪家店卖得最多、赚得最多？
- **数据**：`WZ_SHOE.WZ_ADS_STORE_RANK`
- **字段**：`rank_no, store_id, store_name, sales_amount, gross_profit`
- **组件**：明细表 + 条件属性（给 rank_no=1 的行业绩变色，或用排序图标）
- **验收数字**：五马街店销售额 **18,267,148.68** 排第一，四家店都在 1800 万量级

### 表 ② 月度趋势

- **业务问题**：销售走势如何？退货集中在哪个月？
- **数据**：`WZ_SHOE.WZ_ADS_MONTH_SALES`
- **字段**：`stat_month, sales_qty, sales_amount, gross_profit, return_qty`
- **组件**：折线图（销售额）+ 柱形图（退货量），共用一个月份横轴
- **验收数字**：2025-07 大促是销售峰值；2027-01 无销售、只剩 10 件跨月退货（这就是数仓层专门补"纯退货月"行的原因）

### 表 ③ 每店 TOP3 商品

- **业务问题**：每家店卖得最好的 3 个商品是什么？
- **数据**：`WZ_SHOE.WZ_ADS_STORE_TOP3_PRODUCT`
- **字段**：`store_id, store_name, rank_in_store, sku_id, shoe_type, sales_amount`
- **组件**：按 store_name 分组的明细表，组内按 rank_in_store 排序
- **验收数字**：五马街店 sku31=**748,637.07**、sku28=727,139.97、sku40=687,689.16（口径是 SUM 总销售额，不是单笔最大）

---

## 3. 拼成一张经营看板

用决策报表（`.frm`）或 FVS 把三张表 + 一个标题组件拼到一屏。要求：

- 顶部放一个「门店销售额合计」指标卡（对 store_rank 的 sales_amount 求和 ≈ 7300 万）
- 三块内容分区清晰，一眼能看出「排名 / 趋势 / 爆款」
- 截图存 `docs/04_经营看板.png`

---

## 4. 收尾（自己先答，别看我给的答案）

**费曼 1 题**：
> 为什么可视化层读 ADS 表，不直接读 DWD 明细表？如果说不出"性能 + 口径统一"两个点，等于这几层数仓白搭了。

**面试 3 问**：
1. 报表里"销售额"这个数字，从 ODS 到 ADS 经过了哪些处理？
2. FineReport 读达梦，和之前 FineBI 读达梦，工程上有什么不一样？
3. 三张图给老板看，你会按什么顺序讲？为什么？

---

## 5. GitHub 归档

看板截图 + 一个简短章节加进 README，commit + push。这次改动小，别再为文件权限折腾——你自己的 cmd 跑一条命令搞定。
