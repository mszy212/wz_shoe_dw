"""
SQL 练习运行环境（零配置）
用法：
  1. 把你的 SQL 写在同目录的 my_answer.sql 里
  2. 运行：python sql/sql_practice_runner.py
  3. 想直接看答案：python sql/sql_practice_runner.py --answer

数据库：C:/finereport_data/sql_practice.db
表：
  fact_sales(sale_id, sale_date, store_id, sku_id, quantity, unit_price, amount)
  dim_store(store_id, store_name)
"""
import sqlite3, sys, os

DB = r'C:\finereport_data\sql_practice.db'
HERE = os.path.dirname(os.path.abspath(__file__))

SAMPLE = """
-- 示例查询：各店各月订单数
SELECT s.store_name, substr(f.sale_date, 1, 7) AS ym, COUNT(*) AS orders
FROM fact_sales f
JOIN dim_store s ON f.store_id = s.store_id
GROUP BY s.store_name, ym
ORDER BY s.store_name, ym
LIMIT 10;
"""

ANSWER = """
-- 每家店销售额最高的月份（窗口函数）
WITH month_sum AS (
    SELECT s.store_name,
           substr(f.sale_date, 1, 7) AS ym,
           SUM(f.amount) AS month_amount
    FROM fact_sales f
    JOIN dim_store s ON f.store_id = s.store_id
    GROUP BY s.store_name, ym
),
ranked AS (
    SELECT store_name, ym, month_amount,
           ROW_NUMBER() OVER (PARTITION BY store_name ORDER BY month_amount DESC) AS rn
    FROM month_sum
)
SELECT store_name, ym, ROUND(month_amount, 2) AS month_amount
FROM ranked
WHERE rn = 1
ORDER BY month_amount DESC;
"""

def main():
    con = sqlite3.connect(DB)
    con.row_factory = sqlite3.Row
    cur = con.cursor()

    print('表结构：')
    for t in ('fact_sales', 'dim_store'):
        cols = [r[1] for r in cur.execute(f'PRAGMA table_info({t})')]
        cnt = cur.execute(f'SELECT COUNT(*) FROM {t}').fetchone()[0]
        print(f'  {t} ({cnt} 行): {", ".join(cols)}')
    print()

    if '--answer' in sys.argv:
        sql = ANSWER
        print('=== 参考答案 ===')
    else:
        path = os.path.join(HERE, 'my_answer.sql')
        if not os.path.exists(path):
            with open(path, 'w', encoding='utf-8') as f:
                f.write(SAMPLE)
            print(f'已创建 {path}，里面是示例查询。')
            print('把里面的 SQL 改成你的答案，再运行一次。\n')
            sql = SAMPLE
        else:
            with open(path, encoding='utf-8') as f:
                sql = f.read()
            print('=== 你的答案 ===')

    try:
        cur.execute(sql)
        rows = cur.fetchall()
        if cur.description:
            cols = [d[0] for d in cur.description]
            print(' | '.join(cols))
            print('-' * 60)
            for row in rows[:30]:
                print(' | '.join(str(row[c]) for c in cols))
            if len(rows) > 30:
                print(f'... 共 {len(rows)} 行，只显示前 30 行')
        else:
            con.commit()
            print('执行完成，无返回集')
    except Exception as e:
        print('SQL 错误：', e)
    finally:
        con.close()

if __name__ == '__main__':
    main()
