# 导入库
import random as rd
import csv 
import datetime as dt
rd.seed(42)
#创建三个表 总体shoe_date shoe_store shoe_product
# 开门 造笔 写笔头 
stores = ['五马街店','万象城店','乐清店','瑞安店']
f_store = open('shoe_store.csv', 'w', encoding='utf-8', newline='')
writer_store = csv.writer(f_store)
writer_store.writerow(['store_id', 'store_name'])

f_prodct = open('shoe_product.csv', 'w', encoding='utf-8', newline='')
writer_product = csv.writer(f_prodct)
writer_product.writerow(['sku_id', 'sku_name', 'shoe_type', 'cost_price', 'rate', 'list_price'])

f_all = open('fact_sales.csv', 'w', encoding='utf-8', newline='')
writer_all = csv.writer(f_all)
writer_all.writerow(['sale_id','sale_date','store_id', 'sku_id', 'quantity', 'unit_price', 'amount'])

# 退货表
f_return = open('fact_return.csv', 'w', encoding='utf-8', newline='')
writer_return = csv.writer(f_return)
writer_return.writerow(['sale_id', 'return_qty', 'return_date'])

for i in range(1,5):
    stores_id = i
    stores_name = stores[stores_id-1]
    writer_store.writerow([stores_id, stores_name]) 
# 创建字典
sku_dict = {} 
for i in range(1,61):
    sku_id = i
    sku_name = rd.choice(['男皮鞋','女单鞋','运动鞋','凉拖鞋','童鞋'])
    shoe_type = rd.randint(30, 45)
    cost_price = round(rd.uniform(50, 500),2)
    rate = round(rd.uniform(2.5, 4.0),2)
    list_price = round(cost_price * rate,2)
    sku_dict[sku_id] = { 'cost_price': cost_price, 'rate': rate, 'list_price': list_price, 'sku_name': sku_name }
    writer_product.writerow([sku_id, sku_name, shoe_type, cost_price, rate, list_price])
  

start_date = dt.date(2025, 1, 1)
end_date = dt.date(2026, 12, 31)
sale_id = 1 #设置小票为1 之后自增1

# 日期从2025-1-1到2026-12-31的订单

while start_date <= end_date:
    sale_date = start_date
    # 4家店，每家店每天都要开门
    for i in range(1,5):
        store_id = i
        # 大促周店2抽 20~30，其余 10~20
        if store_id == 2 and dt.date(2026,6,1) <= sale_date <= dt.date(2026,6,7):
            sku_id_list = rd.sample(range(1,61), k=rd.randint(20,30))
        else:
            sku_id_list = rd.sample(range(1,61), k=rd.randint(10,20))
        # 将9月1到15日不写销售行为空
        if store_id == 4 and dt.date(2026, 9, 1) <= sale_date <= dt.date(2026, 9, 15):
            continue

        
        
        for j in sku_id_list:
         
            if sku_dict[j]['sku_name'] == '凉拖鞋' and 5<= sale_date.month <= 8 :
                quantity = rd.randint(2,5)
            else:
                quantity = rd.randint(1,3)           
           
            # 实收单价
            unit_price = round(sku_dict[j]['list_price']  * rd.uniform(0.7, 1),2)
            # 实收金额
            amount = round(unit_price * quantity,2)
    # 大促周折扣 0.5~0.7，其余 0.7~1.0
            if store_id == 2 and dt.date(2026,6,1) <= sale_date <= dt.date(2026,6,7):
                unit_price = round(sku_dict[j]['list_price']  * rd.uniform(0.5, 0.7),2)
                amount = round(unit_price * quantity,2)
            else:
                pass            
    # 几乎会有百分之一的货会被退,退货日期一般在购买的15天内,退货数量一般是购买数量的随机不超过购买数量的随机数
            if rd.random() < 0.01:
                return_qty = rd.randint(1, quantity)
                return_date = sale_date + dt.timedelta(days=rd.randint(1,15))
                writer_return.writerow([sale_id, return_qty, return_date])             
            writer_all.writerow([sale_id, sale_date, store_id, j, quantity, unit_price, amount])

            sale_id += 1
    start_date += dt.timedelta(days=1)

f_all.close()
f_store.close()
f_prodct.close()
f_return.close()


print('-------------------')
# print(sku_dict)
with open('fact_sales.csv', 'r', encoding='utf-8') as f:
    row = list(csv.reader(f))
    print('总行数:', len(row)) 
    print('前 3 行:', row[:3])
    print('最后 1 行:', row[-1])    