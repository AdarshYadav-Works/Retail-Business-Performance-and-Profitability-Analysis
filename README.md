# Retail Business Performance & Profitability Analysis

**Adarsh Yadav · SQL, Python and retail analytics**

Should a retailer reduce deep discounts or change replenishment orders first? This analysis compares margins across six categories and four discount levels. It identifies products worth checking before a buyer commits to more inventory.

[Read the project report](Report.pdf) · [Interactive dashboard source](index.html) · [View the priority products](results/14_priority_products.csv)

![Retail performance overview with completed-order metrics, category margins, discount margins and daily unit sales](preview/Retail_Summary.png)

## Viewing the project

Download the `index.html` dashboard file and open it locally in Chrome, Edge or Firefox. The data and scripts are embedded. No Office software, database installation or web server is needed to view it. A repository's source preview may display the underlying HTML.

- **Overview** filters completed orders by country, category, year and quarter. Select a category in the chart to focus on its results. The category ranking remains visible for comparison.
- **Discount test** shows what could happen if the discount on qualifying lines changed from 15% to 10%. Move the volume slider. The top cards always show actual historical values.
- **Product review** uses a fixed, three-year comparison across all markets. Search by code, change the review group, sort or export filtered rows. This view has independent filters.

## Results

| Measure | Completed orders only |
| --- | ---: |
| Distinct orders | 89,114 |
| Order lines | 212,030 |
| Units | 293,094 |
| Sales after line discounts | 54,033,377.13 |
| Product cost | 26,799,761.46 |
| Gross profit | 27,233,615.67 |
| Gross margin | 50.40% |

The original file contains 237,537 lines from 100,000 orders, dated January 2023 through December 2025. The analysis excludes 5,217 partially refunded, 2,976 cancelled and 2,693 refunded orders. It cannot establish cash receipts, actual net revenue or net profit. The currency is unspecified.

### Pricing decision

Full-price lines earned a 51.99% gross margin. Lines sold at around 15% off earned 43.47%. The 8.52 percentage point gap exceeds the 1.76-point difference between Electronics and Beauty. The association may reflect different products or buyers. Randomly test two offers on comparable eligible shoppers and track gross profit per eligible shopper, conversion and refunds.

For lines originally sold at 15% off, the constant-volume scenario adds 5% of the original pre-discount value to gross profit. Multiply that result by the retained share of units to model volume loss. At a fixed product mix and unit costs, a decline of 11.92% would offset the higher unit profit. No pilot has taken place.

### Buying decision

All 1,200 products generated positive gross profit. February had the lowest combined sales volume, yet it led in units per calendar day. Check daily demand by market before setting seasonal reorder quantities.

Use inclusive first quartiles and strict comparisons. The screen selects products below both 74 units in 2025 and the full-period product margin threshold of about 39.89%. Among 67 flagged products, 19 also sold fewer than 73 units in 2024. Check stockouts, current quantities, open purchase orders and supplier lead time for these 19 before changing purchases. The source has no inventory balances or subcategory labels. Product identifiers provide detail below category.

Selling pace is 1,096 calendar days divided by units sold for each product. Pearson correlation with product gross margin is 0.0118, a weak linear relationship. This calculation assumes a common observation window. Product availability is unknown. To calculate true inventory days, obtain average inventory at cost and divide it by cost of goods sold for the same period, then multiply by days in the period.

## Reproduction and checks

The output files are ready to use. To regenerate the CSV tables and dashboard, extract the entire project folder and run the following from the directory containing this README. Use Python 3.10 or later with standard SQLite support. No additional Python packages are needed.

```sh
python analysis/run.py
```

| Location | Purpose |
| --- | --- |
| [data](data/) | Original CSV in a ZIP and attribution |
| [01_prepare.sql](analysis/01_prepare.sql) | Table schema and completed-order view |
| [02_analysis.sql](analysis/02_analysis.sql) | Twelve named SQL queries, including data checks and product-quarter totals |
| [03_dashboard.sql](analysis/03_dashboard.sql) | Summary cells with distinct basket counts |
| [run.py](analysis/run.py) | Load data, check arithmetic, run SQL, compute quartiles, correlation and scenarios, and build HTML |
| [results](results/) | Sixteen CSV tables and a validation log |
| [Dashboard template](analysis/dashboard_template.html) | Source template populated during the build |
| [Static summary](preview/Retail_Summary.png) | Visual overview for readers who cannot run the interactive file |

The script reads `data/sales_lines.zip` directly. Leave that archive compressed. The SQL uses SQLite. Run the Python entry point so the CSV is imported before the queries execute. Monetary columns are loaded as integer hundredths. The script checks source identity, completeness, unique keys, price and cost equations, order consistency and totals. Rounding occurs for presentation. Gross margin is total gross profit divided by total sales. Orders can span categories, so avoid adding category-level order counts. Every order belongs to one month and one market.

The dashboard uses calendar quarters to compare countries across hemispheres. All three years together cover 1,096 days. The preview image summarizes the unfiltered results.

## Source and project scope

This project reuses the synthetic sales data from an earlier sales trend analysis. It adds new SQL queries, product screening, daily demand comparisons, a discount scenario and a standalone dashboard.

Data by [Analytics Engineering](https://www.analyticsengineering.com/datasets/ecommerce-sales), under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). See [attribution and changes](data/ATTRIBUTION.md). This educational project was prepared with AI assistance.
