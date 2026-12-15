import os
import duckdb
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from statsmodels.stats.proportion import proportions_ztest, confint_proportions_2indep

os.makedirs("charts", exist_ok=True)
con = duckdb.connect()
con.sql("CREATE TABLE sessions AS SELECT * FROM read_csv_auto('data/online_shoppers_intention.csv')")

# ---- Checks ----
print("Purchases without a value page:",
      con.sql("SELECT COUNT(*) FROM sessions WHERE Revenue AND PageValues = 0").fetchone()[0])

con.sql("CREATE TABLE sessions_dedup AS SELECT DISTINCT * FROM sessions")
print("\nConversion by visitor type, full vs deduplicated:")
for t in ("sessions", "sessions_dedup"):
    print(t)
    print(con.sql(f"""SELECT VisitorType, COUNT(*) AS n,
        ROUND(100.0*AVG(Revenue::INT),2) AS conv_pct
        FROM {t} GROUP BY 1 ORDER BY n DESC""").df())

# ---- Z-test: new vs returning ----
new = con.sql("SELECT SUM(Revenue::INT), COUNT(*) FROM sessions WHERE VisitorType='New_Visitor'").fetchone()
ret = con.sql("SELECT SUM(Revenue::INT), COUNT(*) FROM sessions WHERE VisitorType='Returning_Visitor'").fetchone()
z, p = proportions_ztest([new[0], ret[0]], [new[1], ret[1]])
low, high = confint_proportions_2indep(new[0], new[1], ret[0], ret[1], method="wald")
print(f"\nNew {new[0]/new[1]:.4f} vs Returning {ret[0]/ret[1]:.4f}")
print(f"z={z:.2f}, p={p:.2e}, 95% CI of difference: [{low:.4f}, {high:.4f}]")

def save(fig, name):
    fig.tight_layout()
    fig.savefig(f"charts/{name}.png", dpi=150)
    plt.close(fig)

# 1. Value-page split
d = con.sql("""SELECT CASE WHEN PageValues>0 THEN 'Reached value page' ELSE 'No value page' END seg,
    COUNT(*) n, 100.0*AVG(Revenue::INT) c FROM sessions GROUP BY 1 ORDER BY c DESC""").df()
fig, ax = plt.subplots(figsize=(6, 4))
ax.bar(d.seg, d.c)
ax.set_ylabel("Conversion rate (%)")
ax.set_title("Conversion by value-page reach (n=12,330)")
save(fig, "1_value_page_split")

# 2. Visitor type
d = con.sql("""SELECT VisitorType, COUNT(*) n, 100.0*AVG(Revenue::INT) c
    FROM sessions GROUP BY 1 ORDER BY n DESC""").df()
fig, ax = plt.subplots(figsize=(6, 4))
ax.bar(d.VisitorType, d.c)
ax.set_ylabel("Conversion rate (%)")
ax.set_title("Conversion by visitor type")
save(fig, "2_visitor_type")

# 3. Month
order = ["Feb","Mar","May","June","Jul","Aug","Sep","Oct","Nov","Dec"]
d = con.sql("SELECT Month, COUNT(*) n, 100.0*AVG(Revenue::INT) c FROM sessions GROUP BY 1").df()
d["Month"] = d["Month"].astype("category").cat.set_categories(order, ordered=True)
d = d.sort_values("Month")
fig, ax = plt.subplots(figsize=(8, 4))
ax.plot(d.Month.astype(str), d.c, marker="o")
ax.set_ylabel("Conversion rate (%)")
ax.set_title("Conversion by month (Jan and Apr not in data)")
save(fig, "3_month")

# 4. Traffic type
d = con.sql("""SELECT TrafficType::VARCHAR t, COUNT(*) n, 100.0*AVG(Revenue::INT) c
    FROM sessions GROUP BY 1 HAVING COUNT(*)>=100 ORDER BY c DESC""").df()
fig, ax = plt.subplots(figsize=(8, 4))
ax.bar(d.t, d.c)
ax.set_xlabel("Traffic type (anonymized code)")
ax.set_ylabel("Conversion rate (%)")
ax.set_title("Conversion by traffic type (types with 100+ sessions)")
save(fig, "4_traffic_type")
print("\nCharts saved in ./charts")
