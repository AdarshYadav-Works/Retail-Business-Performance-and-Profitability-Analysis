"""Reproduce Task 9 with Python 3.10+ and its built-in SQLite. No downloads required."""
from pathlib import Path
import io, zipfile, csv, sqlite3, statistics as stats, json, re, hashlib, sys
from datetime import date
from decimal import Decimal

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
OUT = ROOT / 'results'
OUT.mkdir(exist_ok=True)
SRC = ROOT / 'data' / 'sales_lines.zip'
with zipfile.ZipFile(SRC) as datafile:
    raw = datafile.read('sales_lines.csv')
digest = hashlib.sha256(raw).hexdigest()
if digest != '892cf97f0fc21170cd36081324ea6e7a6109dc23804a494c841e6d891e86ade6':
    raise ValueError('Use the original 2023-25 flat file supplied in data/.')
con = sqlite3.connect(':memory:')
con.executescript((HERE/'01_prepare.sql').read_text(encoding='utf-8'))

def money(value):
    z = Decimal(value)*100
    if z != int(z): raise ValueError('Expected at most two decimal places')
    return int(z)

def load():
    with io.TextIOWrapper(io.BytesIO(raw), encoding='utf-8-sig', newline='') as fp:
        rows = csv.reader(fp)
        assert next(rows) == 'order_item_id order_id order_date order_month order_status customer_id country_code acquisition_channel customer_segment product_id product_name category quantity unit_price discount_amount line_total line_cost gross_profit'.split()
        for i,row in enumerate(rows,2):
            if len(row)!=18 or not all(v.strip() for v in row): raise ValueError(f'Blank or invalid field, line {i}')
            date.fromisoformat(row[2])
            yield (*row[:12],int(row[12]),*map(money,row[13:]))

def save(name, records):
    with (OUT/(name+'.csv')).open('w',newline='',encoding='utf-8') as fp:
        w=csv.DictWriter(fp,fieldnames=list(records[0]))
        w.writeheader()
        w.writerows(records)

def as_money(x):
    return f'{x:.2f}'

with con:
    con.executemany('INSERT INTO sales VALUES ('+','.join(['?']*18)+')',load())
print('Loaded the complete source file.',flush=True)
con.row_factory=sqlite3.Row
blocks=re.split(r'^-- export: (\w+)\s*$',(HERE/'02_analysis.sql').read_text(encoding='utf-8'),flags=re.M)
tables={}
for name,query in zip(blocks[1::2],blocks[2::2]):
    tables[name]=[dict(r) for r in con.execute(query)]
    save(name,tables[name])
a=tables['01_audit'][0]
k=tables['03_completed_kpis'][0]
assert (a['source_lines'],a['unique_line_ids'],a['source_orders'])==(237537,237537,100000)
assert not any(a[f] for f in ('sales_errors','profit_errors','month_errors','mixed_orders','inconsistent_skus'))
assert (a['calendar_dates'],a['first_date'],a['last_date'])==(1096,'2023-01-01','2025-12-31')
assert sum(m['days'] for m in tables['07_monthly'])==1096
assert [r['discount_pct'] for r in tables['05_discount']]==[0,5,10,15]
assert k['orders']==89114 and k['products']==1200 and k['loss_lines']==0
assert k['sales']==54033377.13 and k['gross_profit']==27233615.67
assert sum(r['orders'] for r in tables['02_order_status'])==a['source_orders']
for table,rows in list(tables.items())[3:]:
    for key in ['sales','gross_profit','units']:
        assert round(sum(r[key] for r in rows),2)==k[key],(table,key)
# Use unrounded ratios to compare products. Inclusive quartiles interpolate at index (n-1)*p.
products=tables['10_product']
margins=[100*p['gross_profit']/p['sales'] for p in products]
pace=[1096/p['units'] for p in products]
q1=lambda seq:stats.quantiles(seq,n=4,method='inclusive')[0]
cut24=q1([p['units_2024'] for p in products])
cut25=q1([p['units_2025'] for p in products])
cutm=q1(margins)
r=stats.correlation(pace,margins)
for p,margin in zip(products,margins):
    low=(p['units_2025']<cut25 and margin<cutm)
    p['review']='Priority' if low and p['units_2024']<cut24 else ('Watch' if low else 'Other')
review=sorted([p for p in products if p['review']!='Other'],key=lambda p:(p['review'],p['units_2025'],p['sku']))
priority=[p for p in review if p['review']=='Priority']
assert (len(review),len(priority))==(67,19)
save('13_review_list',review)
save('14_priority_products',priority)
save('15_sales_pace',[dict(products=len(products),calendar_days=1096,units_2024_q1=cut24,units_2025_q1=cut25,
    margin_pct_q1=round(cutm,6),pearson_days_per_unit_vs_margin=round(r,6),flagged=len(review),
    priority=len(priority),priority_sales=as_money(sum(p['sales'] for p in priority)),
    priority_gross_profit=as_money(sum(p['gross_profit'] for p in priority)))])
# Reprice only the lines sold at about 15% off. This is arithmetic, not a demand forecast.
high=tables['05_discount'][-1]
base=high['gross_profit']
at_ten=base+0.05*(high['sales']+high['discount_value'])
threshold=100*(1-base/at_ten)
save('16_discount_scenarios',[dict(simulated_volume_drop_pct=round(v,5),current_profit=as_money(base),
    proposed_profit=as_money(at_ten*(1-v/100)),change=as_money(at_ten*(1-v/100)-base)) for v in [0,5,10,threshold,15,20]])
cells=[list(x) for x in con.execute((HERE/'03_dashboard.sql').read_text(encoding='utf-8'))]
assert len(cells)==36*5*7
for dim in ['All']+sorted({p['category'] for p in products}):
    sub=[x for x in cells if x[3]==dim]
    match=k if dim=='All' else next(c for c in tables['04_category'] if c['category']==dim)
    assert sum(x[4] for x in sub)==match['orders']
    assert sum(x[6] for x in sub)==round(match['sales']*100)
    assert sum(x[7] for x in sub)==round(match['gross_profit']*100)
    assert all(sum(x[8:16:2])==x[6] and sum(x[9:16:2])==x[7] for x in sub)
payload=dict(cells=cells,products=[[p[c] for c in ['sku','category','units_2023','units_2024','units_2025','sales','gross_profit','review']] for p in products])
template=HERE/'dashboard_template.html'
if template.exists():
    html=template.read_text(encoding='utf-8').replace('__PAYLOAD__',json.dumps(payload,separators=(',',':')))
    (ROOT/'index.html').write_text(html,encoding='utf-8')
log=f'''Task 9  /  automated validation
Python {sys.version.split()[0]}   SQLite {sqlite3.sqlite_version}
Source SHA-256  {digest}
PASS   All 237,537 source lines have 18 populated fields and unique line IDs.
PASS   Valid dates, one date, status and country per order, one category and name per SKU.
PASS   Every line reconciles to quantity x price less discount, and sales less cost.
PASS   All 100,000 orders accounted for across four statuses.
PASS   All 1,096 days covered by completed orders.
PASS   Completed orders  {k['orders']:,}   Sales  {k['sales']:,.2f}   Gross profit  {k['gross_profit']:,.2f}
PASS   Sales, units and gross profit reconcile in all nine analytical breakdowns.
PASS   All 1,260 dashboard cells reconcile by discount. Category and overall order counts verified.
PASS   {len(review)} products flagged, including {len(priority)} priority products.
Pearson r  {r:.6f}   Break-even unit volume decline  {threshold:.5f}%
'''
(OUT/'validation.txt').write_text(log,encoding='utf-8')
print(log)
con.close()
