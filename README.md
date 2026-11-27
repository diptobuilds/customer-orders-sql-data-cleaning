# Customer Orders Data Cleaning with SQL

## Project Overview

This project demonstrates a practical data-cleaning workflow using **MySQL 8.0** and **MySQL Workbench** on a deliberately messy customer-orders dataset.

The goal was to preserve the original source values, create cleaned columns for analysis, standardize inconsistent labels and formats, and document unresolved data-quality issues.

## Dataset and Tools

- **Dataset:** Dirty Customer Orders
- **Database:** MySQL
- **Environment:** MySQL Workbench 8.0 CE
- **Original records:** 149
- **Records in the cleaned working table:** 142

> Dataset source: https://github.com/NojoudCodes/Dirty-Data-Practice-Customer-Orders

## Work Performed

- Investigated missing values and blank strings.
- Investigated repeated customer IDs and duplicate-looking rows.
- Removed seven rows identified as duplicates during the workflow.
- Standardized category labels, such as `SPORTS`, `Sport`, and `sports` to `Sports`.
- Standardized country labels, such as `USA`, `U.S.A.`, and `united states` to `United States`.
- Cleaned name spacing and applied basic title casing in a separate `Name_Clean` column.
- Trimmed and lowercased email addresses in `Email_Clean`.
- Removed non-digit formatting characters from phone numbers in `Phone_Clean`.
- Converted mixed-format signup dates into ISO-style `YYYY-MM-DD` values in `SignupDate_Clean`.
- Converted formatted order amounts into numeric values in `OrderAmount_Clean`, including parenthesized negative amounts.
- Ran final checks for missing values, duplicates, numeric ranges, and negative amounts.

## Final Quality Checks

The final audit returned the following results for the 142-row working table:

| Check | Result |
|---|---:|
| Total records | 142 |
| Missing customer IDs | 0 |
| Missing names | 0 |
| Missing emails | 13 |
| Missing phone numbers | 3 |
| Missing countries | 0 |
| Missing signup dates | 0 |
| Missing categories | 0 |
| Missing order amounts | 30 |
| Non-missing numeric order amounts | 112 |
| Negative order amounts | 21 |
| Distinct negative amount values | 19 |

The minimum cleaned order amount was `-2454.49`, the maximum was `2491.63`, and the average of non-missing amounts was `725.20`.

## Decisions and Limitations

1. **Missing values were not invented.** Missing email, phone, and order-amount values remain missing.
2. **Negative amounts were retained.** Parenthesized values were interpreted as negative numbers, but their business meaning (for example, refunds or reversals) was not confirmed.
3. **Country mapping includes an assumption.** The source value `CA` was mapped to `Canada` based on the `Country` column context. This should be checked against source documentation in a production workflow.
4. **Country and currency consistency are not fully verified.** Some original order amounts contained a `USD` suffix, but the currency of every row was not independently confirmed. Do not treat the calculated average as a confirmed USD average.
5. **Phone cleaning is formatting-only.** Removing punctuation and symbols does not prove a phone number is valid or dialable. The cleaned column does not retain the original `+` notation.
6. **Name title casing is approximate.** The original name is preserved; the cleaned version applies a simple title-case rule that may not reflect every person's preferred or culturally correct spelling.
7. **Duplicate handling requires context.** Seven rows were removed during the workflow after duplicate investigation. The final cleaned table had no repeated `CustomerID` values and no exact duplicate combinations across the checked cleaned fields. In a real order system, multiple orders per customer can be legitimate, so duplicate removal should be supported by a defined business key and source rules.

## Key SQL Techniques

- `GROUP BY` and `HAVING` for duplicate checks
- `CASE` for standardizing categories and countries
- `TRIM()` and `REGEXP_REPLACE()` for whitespace and formatting cleanup
- `LOWER()` and `UPPER()` for consistent casing
- `STR_TO_DATE()` and date-format checks for mixed date strings
- Numeric conversion and aggregation with `COUNT()`, `MIN()`, `MAX()`, and `AVG()`
- `IS NULL` checks and conditional aggregation for quality audits

## Suggested Repository Structure

Customer-Orders-SQL-Data-Cleaning/
├── README.md
├── SQL/
│   └── Dirty-Customer-Data-Cleaning-Queries-workflow.sql
└── Screenshots/
    ├── data-quality-checks.png
    ├── cleaned-data.png
    └── final-validation.png
```

## Project Scope

This project demonstrates SQL data cleaning and quality validation using MySQL. Original source columns were preserved alongside cleaned columns to support comparison and traceability.

The cleaning process involved standardizing inconsistent values, normalizing formats, investigating duplicates, and validating the resulting data.

Some assumptions and limitations remain documented in this README. The cleaning process does not independently verify the truth or business meaning of every source value.
