# Purchase Funnel Analysis

This project analyzes product interaction events from the SIGIR eCom 2021 Data Challenge dataset and visualizes purchase paths in Tableau. The analysis is for non-commercial research and educational purposes.

## Project contents

- [`sql_queries/funnel_starts_from_details.sql`](sql_queries/funnel_starts_from_details.sql) prepares Sankey links for product detail views, add-to-cart actions, and their recorded outcomes.
- [`sql_queries/funnel_starts_from_add.sql`](sql_queries/funnel_starts_from_add.sql) summarizes the add-to-cart-to-purchase funnel without requiring a detail view.
- `datasets/` contains local aggregate query outputs used to describe the results. The folder is ignored by Git and should not be committed.

The queries use the BigQuery table `purchase-funnel-project.coveo_raw.browsing_train`. Adjust the table reference if using a different project or dataset.

## Methodology

Both funnels use a **session-product pair** as the unit of analysis: one hashed session ID and one product SKU. Actions are matched only within the same pair. A pair is counted once at each applicable stage, even if an action occurs repeatedly. Therefore, these counts represent session-product paths, not units sold, revenue, or unique sessions.

### Default funnel: Viewed details → Add to cart → Purchase or remove

A pair enters this path if a product detail event is followed by an add-to-cart event for that product in the same session. The query selects the latest add after the detail view, then assigns the pair to the first recorded `purchase` or `remove` after that add. If no add follows the detail view, the pair flows to **Did not add to cart**. If an add occurs but neither outcome is recorded afterward, it flows to **No recorded outcome**.

### Alternative funnel: Add to cart → Purchase

A pair qualifies when an add-to-cart event is followed by a purchase event for the same product in the same session. A detail view is not required, and `remove` is not used as a condition. The query reports added session-product pairs and the subset with a later purchase.

## Results

### Default detail-first path

- **7,121,576** session-product pairs had a recorded detail view.
- **253,833** of those pairs reached add to cart (**3.6%**).
- **47,328** pairs reached purchase after add (**18.6% of added pairs; 0.7% of detail-view pairs**).
- **188** pairs had a recorded remove after the qualifying add (**0.07% of added pairs**).
- **206,317** added pairs had no later purchase or remove recorded (**81.3%**).

### Alternative add-to-cart path

- **288,303** session-product pairs had an add-to-cart event.
- **55,850** had a later purchase (**19.4%**).

The two funnels use the same session-product grain but different entry criteria, so their totals are not directly comparable as a simple before-and-after split. “No recorded outcome” means no later purchase or remove event was found in the analyzed data; it does not establish why the path ended.

## Tableau

Interactive dashboard: [View Purchase Funnels on Tableau Public](https://public.tableau.com/views/purchase_funnels/PurchaseFunnels)

Use the default query output fields `source`, `target`, and `session_product_pairs` to configure the Sankey source, target, and link size. Use the alternative query output for the two-stage Add to cart → Purchase funnel.

## Data use and attribution

The raw dataset is stored privately in BigQuery and is not included in this repository. Do not publish the dataset, copies, extracts, rows, or other data contents. The local Tableau packaged workbook may contain embedded extracts and is ignored by Git; check the dataset LICENSE before sharing it or other derived outputs.

**Data source:** SIGIR eCom 2021 Data Challenge dataset, provided by Coveo. Used for non-commercial research and educational purposes under Coveo’s Terms & Conditions. The dataset is not included in this repository. Coveo does not endorse this project.
