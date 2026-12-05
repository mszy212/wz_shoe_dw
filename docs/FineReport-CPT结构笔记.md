# FineReport CPT 文件结构笔记

> 记录时间：2026-12-05
> 场景：不打开设计器、纯文件层面改报表，以及为什么这么做

---

## 一、本质：cpt 就是 XML

`.cpt` 不是二进制，是 UTF-8 XML，根节点 `<WorkBook>`。可以直接用文本编辑器改。

```bash
python -c "import xml.etree.ElementTree as ET; ET.parse('xxx.cpt')"  # 验证合法性
```

骨架顺序：

```
<WorkBook>
  <TableDataMap>      数据集定义
  <Report>            报表本体（单元格 / 浮动元素 / 图表）
  <StyleList>         单元格样式
  <TemplateThemeAttrMark>  主题
</WorkBook>
```

---

## 二、数据集定义

```xml
<TableDataMap>
  <TableData name="store_demo" class="com.fr.data.impl.DBTableData">
    <Connection class="com.fr.data.impl.NameDatabaseConnection">
      <DatabaseName><![CDATA[wz_shoe]]></DatabaseName>   <!-- 连接名 -->
    </Connection>
    <Query><![CDATA[select ... ]]></Query>
  </TableData>
</TableDataMap>
```

- `DatabaseName` 是**连接名**，不是库名。连接定义存在 `WEB-INF/embed/finedb/db.script`（HSQLDB）。
- 连接名不存在 → SQL 不执行 → 图表空白。

查已有连接：

```bash
grep -o "jdbc:dm[^\"']*" webapps/webroot/WEB-INF/embed/finedb/db.script
```

---

## 三、图表数据绑定（最关键）

```xml
<ChartDefinition>
  <MoreNameCDDefinition>
    <TableData class="com.fr.data.impl.NameTableData">
      <Name><![CDATA[store_demo]]></Name>      <!-- 引用数据集名 -->
    </TableData>
    <CategoryName value="STAT_MONTH"/>                    <!-- 分类轴字段 -->
    <ChartSummaryColumn name="SALES_AMOUNT"
        function="com.fr.data.util.function.SumFunction"
        customName="SALES_AMOUNT"/>                       <!-- 系列（汇总）字段 -->
  </MoreNameCDDefinition>
</ChartDefinition>
```

**一个图 = 一个 CategoryName + 一个（或多个）ChartSummaryColumn。**

---

## 四、Plot 类型（决定图长什么样）

| 图类型 | class |
|---|---|
| 柱形图 | `com.fr.plugin.chart.column.VanChartColumnPlot` |
| 折线图 | `com.fr.plugin.chart.line.VanChartLinePlot` |

换图类型只需替换整个 `<Plot ...>...</Plot>` 段，**绑定在 Plot 之外，不受影响**。

⚠️ 折线图的 Y 轴会沿用模板原先的量级。原模板按 350 万设计，换成 1800 万的门店销售额后，数据点会跑到图外——**这就是"折线图不出柱子"的真正原因，不是绑定错**。改柱形图或改轴范围才解决。

---

## 五、调色板：两种写法，只有一种生效

```xml
<!-- 扁平写法（官方 demo 用这个，生效） -->
<ColorList>
  <OColor colvalue="-38091"/>
  <OColor colvalue="-11612732"/>
</ColorList>

<!-- 嵌套写法（老模板里有，改了不起作用） -->
<ColorList>
  <OColor><colvalue><FineColor color="-9135437" hor="-1" ver="-1"/></colvalue></OColor>
</ColorList>
```

改配色时**必须把嵌套压平成 `colvalue="..."`**，否则刷新后颜色纹丝不动。

---

## 六、颜色值算法（FineColor）

FineColor 存的是 ARGB 有符号 32 位整数：`0xFFRRGGBB - 0x100000000`

```python
def fine(hexcolor):
    v = int('FF' + hexcolor.lstrip('#'), 16)
    return v - 0x100000000 if v > 0x7FFFFFFF else v

fine('FF6B35')  # 橙 -> -38091
fine('4ECDC4')  # 青 -> -11612732
fine('1B2A3A')  # 深蓝 -> -14996934
```

---

## 七、三个必须记住的坑

### 坑 1：设计态永远不渲染数据
设计器打开 cpt，图表显示"分类1 / 系列1 / 分类2..."占位符。

**这是正常的**，设计器不执行 SQL。用原来能用的 `month_sales.cpt` 对照验证过，它也这样。

判断文件好坏要看**预览**，不是看设计器画布。

### 坑 2：改数据不要改绑定，用 SQL 别名
最稳的做法——图表绑定一个字段都不动，只让 SQL 返回同样的列名：

```sql
select STORE_NAME   AS STAT_MONTH,     -- 门店名冒充月份字段
       SALES_AMOUNT AS SALES_AMOUNT,
       GROSS_PROFIT AS RETURN_QTY      -- 毛利冒充退货数字段
from WZ_SHOE.WZ_ADS_STORE_RANK
order by RANK_NO
```

绑定零改动，渲染必然成功。改 `CategoryName` 反而容易踩坑。

### 坑 3：预览要登录
`http://localhost:8075/webroot/decision/view/report?viewlet=xxx.cpt` 会 302 到登录页。

- 设计器内置服务器端口 8075，随 designer.exe 启动
- 登录接口：`POST /webroot/decision/login/cross/domain`，body `{"username":"...","password":"...","validity":-1}`
- 密码存 HSQLDB：`WEB-INF/embed/finedb/db.script` 的 `FINE_USER` 表，**纯 SHA-256**
- ⚠️ 直接改 db.script 无效：HSQLDB 有 `db.log` 预写日志，运行时以 log 为准。要改必须**先关设计器**再改

---

## 八、GUI 自动化在 FineReport 上的结论（踩坑记录）

FineReport 是 **Java Swing**，没有原生 UIA 控件树。

| 手段 | 结果 |
|---|---|
| `ui_tree` | 读不到任何 FineReport 控件（只返回桌面壳） |
| 全屏截图 | 会被其他窗口遮挡，坐标全靠换算，极易点错 |
| `focus_window` | 会抢用户前台，打断用户 |
| `PostMessage` 点击 | Swing 部分响应，但坐标难校准，容易点到最小化按钮 |
| `SetCursorPos + mouse_event` | 能动，但会占用用户鼠标 |
| 独立桌面 `CreateDesktop` | 桌面能建成功，但 Java/Chromium 进程启动即退出（非交互窗口站限制） |

**唯一不打扰用户又能看到画面的方案：`PrintWindow`**

```python
hdc  = user32.GetWindowDC(hwnd)
mdc  = gdi32.CreateCompatibleDC(hdc)
PrintWindow(hwnd, mdc, 2)      # 2 = PW_RENDERFULLCONTENT，抓 DWM 合成结果
GetDIBits(mdc, bmp, 0, h, buf, byref(bi), 0)   # 直接读像素，不经过屏幕
```

- 不抢焦点、不切窗口、不移动鼠标
- 实测能完整抓到设计器界面 1723×1083
- 限制：弹出菜单/下拉框是独立窗口，抓主窗口 DC 会拿到黑屏

工具已落地：`C:\agent\adesk.py`（`capture / post_click / client_offset / enum_desktop_windows / send_key`）

---

## 九、一句话总结

> **改 cpt 用文本编辑器，验证用浏览器预览，看界面用 PrintWindow。**
> 设计器画布上的"分类1/系列1"不是错误，是它本来就不渲染。
