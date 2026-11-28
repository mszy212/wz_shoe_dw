# 导入库
import csv
import random as rd
from collections import defaultdict
import datetime as dt
import math
rd.seed(2026)

# 加载shoe_product.csv 将成本价的数据保存在cost_dict中
cost_dict = {}
with open('shoe_product.csv', 'r', encoding='utf-8') as f:
    reader = csv.reader(f)
    next(reader)  # 跳过表头
    for i in reader:
        cost_dict[i[0]] = float(i[3])
# print(cost_dict)

# 读文件 分组、日期、sku_id为键，数量为值的字典，主要用来计算每月每编号每商店采购量
qty_dict = defaultdict(int)
with open('fact_sales.csv', 'r', encoding='utf-8') as f:
    reader = csv.reader(f)
    next(reader)
    for i in reader:
        d = dt.date.strptime(i[1], '%Y-%m-%d')
        purchase_date = dt.date(d.year, d.month, 1)
        key = (i[2], i[3], purchase_date)
        qty_dict[key] += int(i[4])
# 创建 fact_purchase.csv 
with open('fact_purchase.csv', 'w', encoding='utf-8', newline='') as f:
    writer = csv.writer(f)
    writer.writerow([ 'purchase_id','purchase_date','store_id','sku_id',
                     'purchase_qty','unit_cost'])
    purchase_id = 1
    # 遍历字典，计算每月每编号每商店的采购量
    for key, qty in sorted(qty_dict.items()):
        # 解包赋值
        store_id, sku_id, purchase_date = key
        # 进货价要与成本价一致
        unit_cost = cost_dict[sku_id]
        # 采购量 = 当月销量 * 1.1~1.4， 
        purchase_qty = math.ceil(qty * rd.uniform(1.1, 1.4))
        writer.writerow([purchase_id, purchase_date, store_id, sku_id,
                        purchase_qty, unit_cost])
        purchase_id += 1

print('进货行数:', purchase_id - 1)

