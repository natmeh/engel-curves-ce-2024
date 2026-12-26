## Engel Curves from the BLS Consumer Expenditure Survey (2024)

**Question:** How does the share of household spending on food, housing, and other categories change as income rises, and how precisely can we measure it?

![Engel curves by income decile](engel_curves.png)

## Key findings

- **Engel's Law holds: the less you earn, the more of your budget goes to basics.** The poorest 10% of households spend about 28% of their budget on food, while the richest 10% spend about 15%. Housing drops too, from about 40% to 29%.
- **Food, housing, and health are necessities.** When income goes up, people spend more on these, but not by as much as their income grew. The data is strong enough that this pattern is unlikely to be a fluke.
- **Entertainment and transportation grow a little faster than income.** If income goes up 10%, entertainment spending goes up about 11.1% and transportation about 10.6%. Transportation's result is unlikely to be random chance, but it is only barely faster than income.
- **For clothing and education, we can't tell.** Spending on these may simply grow at the same pace as income, and the data can't rule that out. Education is also tricky because its share of the budget is high for the poorest households, dips in the middle, and rises again for the richest. A straight line can't capture that U-shape well.



| Category | Change in budget share when income doubles (pts) | 95% CI | Income elasticity | 95% CI | Reading |
|---|---|---|---|---|---|
| Food | -2.05 | (-2.25, -1.84) | 0.86 | (0.85, 0.87) | Necessity |
| Housing | -2.28 | (-2.58, -1.98) | 0.90 | (0.89, 0.92) | Necessity |
| Health | -0.35 | (-0.48, -0.22) | 0.94 | (0.92, 0.96) | Necessity |
| Apparel | -0.01 | (-0.07, 0.06) | 1.00 | (0.95, 1.04) | Not distinguishable from 1 |
| Education | 0.02 | (-0.15, 0.20) | 1.03 | (0.79, 1.28) | Not distinguishable from 1 (U-shaped) |
| Transportation | 0.57 | (0.43, 0.71) | 1.06 | (1.05, 1.08) | Slightly above 1 |
| Entertainment | 0.28 | (0.22, 0.34) | 1.11 | (1.09, 1.14) | Above 1 |

Full table: [`engel_elasticities_with_ci.csv`](engel_elasticities_with_ci.csv).

## Data

BLS Consumer Expenditure Survey (CE), Public Use Microdata, Interview Survey, 2024 data year ([bls.gov/cex/pumd.htm](https://www.bls.gov/cex/pumd.htm)). I use the five `FMLI` (family-level) files: `fmli241x`, `fmli242`, `fmli243`, `fmli244`, `fmli251`.

- 23,176 households in the files.
- 21,558 after dropping households reporting $0 total spending (shares are undefined for them).
- 21,508 in the regressions (households with positive income, so the log is defined).

Income is imputed pre-tax family income (`FINCBTXM`). Survey weights are `FINLWT21`.

## Method

1. **Build a calendar year of spending.** Each interview reports spending for the current quarter (CQ) and the previous quarter (PQ). To line up with calendar 2024, I use CQ only for the first file (its PQ is 2023), CQ + PQ for the middle files, and PQ only for the last file (its CQ is 2025). Quarterly spending is multiplied by 4 to annualize.
2. **Budget shares.** Category annual spending divided by total annual spending.
3. **Weighted income deciles.** Households are sorted by income and cut into ten groups containing equal shares of the *weighted* population, so each decile represents 10% of U.S. consumer units. Weighted and unweighted results are very similar.
4. **Working-Leser regressions.** For each category, regress the budget share on log income, using survey weights:

$$
w_{\text{category}} = \alpha + \beta \,\ln(\text{income}) + \varepsilon
$$

   The slope times ln(2) gives the change in budget share when income doubles. The income elasticity of spending is

$$
\varepsilon_{\text{category}} \;=\; 1 + \frac{\beta}{\bar{w}_{\text{category}}}
$$

   where $\bar{w}$ is the weighted mean share. For food: 1 + (-0.0295 / 0.2114) ≈ 0.86.
5. **Standard errors from BLS replicate weights.** Through 2024 data, BLS estimates variance with standard Balanced Repeated Replication (BRR) using 44 replicate weights ([BLS documentation](https://www.bls.gov/cex/ce-standarderrors.htm)). In the public files, replicate weights of zero are stored as blanks, so I recode blanks to 0. Regressions are run with `svyglm()` from the R `survey` package, and confidence intervals use the t distribution.

## Data cleaning notes

- **Food definition changed mid-year.** After BLS's 2023 questionnaire redesign, the old food-at-home variable (`FDHOMECQ/PQ`) is empty in the later files. I use `FDHOME` in the first file and the replacement `GROCER` variable in the rest, plus `FDAWAY` (food away from home) throughout. `GROCER` includes some non-food grocery-store items.
- **Mixed column types across files** were handled by reading everything as text and converting needed columns to numbers afterward.

## Limitations

- **Groceries weren't measured the same way in every file**. The first data file defines groceries a little differently from the others. I haven't checked yet how much this changes the food results.
- **I used income, not total spending.** Income can jump around from year to year (a bonus, a layoff), so one year's income may not show what a household can normally afford. Using total spending instead would give somewhat different elasticities.
- **Yearly spending is a rough estimate.** I took three months of spending and multiplied by 4, but people don't spend the same amount every season. The first file is also an early, incomplete release. Trust the percentages (like "15% of the budget") more than the dollar amounts.
- **The elasticity ranges are slightly too narrow.** The math treats each category's average budget share as an exact number, when it is really an estimate too. This makes the elasticities look a bit more certain than they are. The confidence intervals for the slopes don't have this problem, so they are more reliable.
- **Some households were removed early.** I dropped households with zero spending or with zero or negative income (about 7%) before setting up the survey math. The better way is to set it up with everyone first, then narrow it down. Since few households were dropped, the effect should be small.
- **Straight lines can't show curves.** Each category gets one slope,  so the model misses patterns like education's U-shape.
- **This is a snapshot, not cause and effect.** I compared different households in a single year. The results show how richer and poorer households differ, not what would happen if one household got a raise.

## Reproduce it

1. Download the 2024 Interview Survey CSV files from the [BLS PUMD page](https://www.bls.gov/cex/pumd.htm) and put the `fmli*.csv` files in `data/intrvw24/`.
2. Install the R packages: `readr`, `dplyr`, `tidyr`, `ggplot2`, `scales`, `survey`.
3. Set the working directory to this folder and run `engel_curves_analysis.R` from top to bottom.

Outputs: `engel_curves.png` and `engel_elasticities_with_ci.csv`.

## Files

| File | What it is |
|---|---|
| `engel_curves_analysis.R` | Full analysis script |
| `engel_curves.png` | Weighted Engel curves by income decile |
| `engel_elasticities_with_ci.csv` | Slopes, elasticities, and 95% confidence intervals |

## Possible extensions

- **Use total spending instead of income.** Re-run the regressions on log total expenditure and compare the elasticities. This is the textbook approach.
- **Measure the food-definition break.** Compare average food share by input file within each income group, to see how much the change in the food variable matters.
- **Inflation by income group.** Weight each category's CPI price change by each income group's budget shares, to see who feels price increases most.
