library(readr)
library(dplyr)

# CHANGE THIS to the folder where you saved the BLS files
data_dir <- "/Users/natchau/Downloads/intrvw24"

# Look inside that folder and grab only the files
# that start with "fmli" (the household income/spending files)
# and end in ".csv" - this skips the other file types in that folder
fmli_files <- list.files(
  data_dir,
  pattern = "^fmli.*\\.csv$",
  full.names = TRUE
)

# Print out the list of files it found, just to double check
# it grabbed the right 5 quarters
fmli_files

# Open each of those 5 CSV files and stack them into one big combined spreadsheet,
# (reading everything in as text first, since some columns 
# don't match type across files)
fmli <- fmli_files |>
  lapply(read_csv, col_types = cols(.default = "c")) |>   # read each file in, all columns as text
  bind_rows()  

#Seeing the DIMentions of fmli. Shows Rows then Collums
dim(fmli)


# List every column name in our combined data,
# so we can search through them for the ones we need
names(fmli)


# Search that big list for just the income and weight columns
#Search through all my column names, and only show me the ones that contain 
#either 'FINC' or 'FINLWT' somewhere in them.
# FINC = income 
# FINLWT = Survery Weight
names(fmli)[grepl("FINC|FINLWT", names(fmli))]


# Search for spending category columns - 
# these usually end in "CQ" (current quarter $) or "PQ" (previous quarter $)
# Look through all my column names, and show me only the ones that start with 
# FOOD, HOUS, TRAN, APPAR, HEALTH, ENTERT, EDUCA, or TOTEXP.
names(fmli)[grepl("^FOOD|^HOUS|^TRAN|^APPAR|^HEALTH|^ENTERT|^EDUCA|^TOTEXP", names(fmli))]


# Each interview covers the current quarter (CQ) and the previous quarter (PQ), 
# so a calendar year needs CQ and PQ combined for some files.

# Read each quarter file separately (not stacked yet), 
# and tag each one with what "role" it plays for annualizing:
# - "first": use CQ only (its PQ covers 2023, outside our year)
# - "middle": use CQ + PQ together
# - "last": use PQ only (its CQ covers 2025, outside our year)

q1 <- read_csv(fmli_files[1], col_types = cols(.default = "c")) |>
  mutate(quarter_role = "first")

q2 <- read_csv(fmli_files[2], col_types = cols(.default = "c")) |>
  mutate(quarter_role = "middle")

q3 <- read_csv(fmli_files[3], col_types = cols(.default = "c")) |>
  mutate(quarter_role = "middle")

q4 <- read_csv(fmli_files[4], col_types = cols(.default = "c")) |>
  mutate(quarter_role = "middle")

q5 <- read_csv(fmli_files[5], col_types = cols(.default = "c")) |>
  mutate(quarter_role = "last")

# Now stack all 5, with the quarter_role label carried along
fmli <- bind_rows(q1, q2, q3, q4, q5)

dim(fmli)

# Keep only the columns we need: ID, income, weight, quarter tag, 
# and the CQ/PQ pairs for each spending category

# select() grabs just the columns we need instead of all 810.
# GROCERCQ/PQ replace FDHOME in q2-q5 (BLS changed the food questions in 2023).
# mutate(across(...)) then converts those text columns into numbers.
fmli_small <- fmli |>
  select(NEWID, FINCBTXM, FINLWT21, quarter_role,
         starts_with("WTREP"),
         FDHOMECQ, FDHOMEPQ, FDAWAYCQ, FDAWAYPQ,
         GROCERCQ, GROCERPQ,
         HOUSCQ, HOUSPQ,
         APPARCQ, APPARPQ,
         TRANSCQ, TRANSPQ,
         HEALTHCQ, HEALTHPQ,
         ENTERTCQ, ENTERTPQ,
         EDUCACQ, EDUCAPQ,
         TOTEXPCQ, TOTEXPPQ) |>
  mutate(across(
    c(FINCBTXM, FINLWT21,
      starts_with("WTREP"),
      FDHOMECQ, FDHOMEPQ, FDAWAYCQ, FDAWAYPQ, GROCERCQ, GROCERPQ,
      HOUSCQ, HOUSPQ, APPARCQ, APPARPQ,
      TRANSCQ, TRANSPQ, HEALTHCQ, HEALTHPQ, ENTERTCQ, ENTERTPQ,
      EDUCACQ, EDUCAPQ, TOTEXPCQ, TOTEXPPQ),
    as.numeric
  ))

# BLS stores "weight = 0" as a blank cell. Put the zeros back.
fmli_small <- fmli_small |>
  mutate(across(starts_with("WTREP"), ~ coalesce(.x, 0)))

fmli_small <- fmli_small |>
  mutate(
    # Home food: q1 uses the old FDHOMECQ/PQ, q2-q5 use the new GROCERCQ/PQ
    food_home_q = case_when(
      quarter_role == "first"  ~ coalesce(FDHOMECQ, 0),
      quarter_role == "middle" ~ coalesce(GROCERCQ, 0) + coalesce(GROCERPQ, 0),
      quarter_role == "last"   ~ coalesce(GROCERPQ, 0)
    ),
    food_away_q = case_when(
      quarter_role == "first"  ~ coalesce(FDAWAYCQ, 0),
      quarter_role == "middle" ~ coalesce(FDAWAYCQ, 0) + coalesce(FDAWAYPQ, 0),
      quarter_role == "last"   ~ coalesce(FDAWAYPQ, 0)
    ),
    food_total_q = food_home_q + food_away_q,
    housing_q = case_when(
      quarter_role == "first"  ~ coalesce(HOUSCQ, 0),
      quarter_role == "middle" ~ coalesce(HOUSCQ, 0) + coalesce(HOUSPQ, 0),
      quarter_role == "last"   ~ coalesce(HOUSPQ, 0)
    ),
    apparel_q = case_when(
      quarter_role == "first"  ~ coalesce(APPARCQ, 0),
      quarter_role == "middle" ~ coalesce(APPARCQ, 0) + coalesce(APPARPQ, 0),
      quarter_role == "last"   ~ coalesce(APPARPQ, 0)
    ),
    transport_q = case_when(
      quarter_role == "first"  ~ coalesce(TRANSCQ, 0),
      quarter_role == "middle" ~ coalesce(TRANSCQ, 0) + coalesce(TRANSPQ, 0),
      quarter_role == "last"   ~ coalesce(TRANSPQ, 0)
    ),
    health_q = case_when(
      quarter_role == "first"  ~ coalesce(HEALTHCQ, 0),
      quarter_role == "middle" ~ coalesce(HEALTHCQ, 0) + coalesce(HEALTHPQ, 0),
      quarter_role == "last"   ~ coalesce(HEALTHPQ, 0)
    ),
    entertain_q = case_when(
      quarter_role == "first"  ~ coalesce(ENTERTCQ, 0),
      quarter_role == "middle" ~ coalesce(ENTERTCQ, 0) + coalesce(ENTERTPQ, 0),
      quarter_role == "last"   ~ coalesce(ENTERTPQ, 0)
    ),
    educ_q = case_when(
      quarter_role == "first"  ~ coalesce(EDUCACQ, 0),
      quarter_role == "middle" ~ coalesce(EDUCACQ, 0) + coalesce(EDUCAPQ, 0),
      quarter_role == "last"   ~ coalesce(EDUCAPQ, 0)
    ),
    total_q = case_when(
      quarter_role == "first"  ~ coalesce(TOTEXPCQ, 0),
      quarter_role == "middle" ~ coalesce(TOTEXPCQ, 0) + coalesce(TOTEXPPQ, 0),
      quarter_role == "last"   ~ coalesce(TOTEXPPQ, 0)
    )
  )

fmli_small <- fmli_small |>
  mutate(
    food_annual      = food_total_q * 4,
    housing_annual   = housing_q * 4,
    apparel_annual   = apparel_q * 4,
    transport_annual = transport_q * 4,
    health_annual    = health_q * 4,
    entertain_annual = entertain_q * 4,
    educ_annual      = educ_q * 4,
    total_annual     = total_q * 4
  )

summary(fmli_small$food_annual)
#Checking 
# Calculate budget share for each category (spending ÷ total spending)
fmli_small <- fmli_small |>
  mutate(
    food_share      = food_annual / total_annual,
    housing_share   = housing_annual / total_annual,
    apparel_share   = apparel_annual / total_annual,
    transport_share = transport_annual / total_annual,
    health_share    = health_annual / total_annual,
    entertain_share = entertain_annual / total_annual,
    educ_share      = educ_annual / total_annual
  )

# Drop households with $0 total spending (can't compute a meaningful share for them)
fmli_analysis <- fmli_small |>
  filter(total_annual > 0)

dim(fmli_analysis)  # should be around 21,558 rows

# Split households into 10 income groups (deciles)
fmli_analysis <- fmli_analysis |>
  mutate(
    income_decile = ntile(FINCBTXM, 10)
  )

table(fmli_analysis$income_decile)  # check groups are roughly equal-sized

# Build the actual Engel curve data: average share per category, per income decile
engel_summary <- fmli_analysis |>
  group_by(income_decile) |>
  summarize(
    avg_income          = mean(FINCBTXM, na.rm = TRUE),
    avg_food_share      = mean(food_share, na.rm = TRUE),
    avg_housing_share   = mean(housing_share, na.rm = TRUE),
    avg_apparel_share   = mean(apparel_share, na.rm = TRUE),
    avg_transport_share = mean(transport_share, na.rm = TRUE),
    avg_health_share    = mean(health_share, na.rm = TRUE),
    avg_entertain_share = mean(entertain_share, na.rm = TRUE),
    avg_educ_share      = mean(educ_share, na.rm = TRUE)
  )

engel_summary

# Save the old unweighted table so we can compare against it later
engel_unweighted <- engel_summary

# Step 1: Weighted income deciles.
# Sort households from lowest to highest income, then add up their weights as we go.
# When the running total passes 10%, 20%, 30%... of the population, we start a new group.
fmli_analysis <- fmli_analysis |>
  filter(!is.na(FINLWT21), !is.na(FINCBTXM)) |>   # can't weight or rank without these
  arrange(FINCBTXM) |>
  mutate(
    cum_share     = cumsum(FINLWT21) / sum(FINLWT21),
    income_decile = pmin(ceiling(cum_share * 10), 10)
  )

# Step 2: Weighted averages. weighted.mean() works like mean(),
# but lets bigger-weight households count for more.
engel_weighted <- fmli_analysis |>
  group_by(income_decile) |>
  summarize(
    avg_income          = weighted.mean(FINCBTXM, FINLWT21),
    avg_food_share      = weighted.mean(food_share, FINLWT21),
    avg_housing_share   = weighted.mean(housing_share, FINLWT21),
    avg_apparel_share   = weighted.mean(apparel_share, FINLWT21),
    avg_transport_share = weighted.mean(transport_share, FINLWT21),
    avg_health_share    = weighted.mean(health_share, FINLWT21),
    avg_entertain_share = weighted.mean(entertain_share, FINLWT21),
    avg_educ_share      = weighted.mean(educ_share, FINLWT21)
  )

engel_weighted




# Check: total survey weight in each file group
fmli_analysis |>
  group_by(quarter_role) |>
  summarize(total_weight = sum(FINLWT21))

# Keep only households with positive income (you can't take the log of 0 or a negative)
fmli_reg <- fmli_analysis |>
  filter(FINCBTXM > 0) |>
  mutate(log_income = log(FINCBTXM))



shares <- c("food_share", "housing_share", "apparel_share", "transport_share",
            "health_share", "entertain_share", "educ_share")

engel_slopes <- data.frame(
  category = shares,
  slope = sapply(shares, function(s) {
    coef(lm(reformulate("log_income", response = s),
            data = fmli_reg, weights = FINLWT21))["log_income"]
  })
)

# Change in budget share (in percentage points) when income doubles
engel_slopes$pts_per_doubling <- round(engel_slopes$slope * log(2) * 100, 2)


# Tidy up the row labels so the table is easier to read
rownames(engel_slopes) <- NULL

# Step 1: the average share of the budget each category takes up (weighted).
# We need this to turn "slope" into "elasticity."
engel_slopes$mean_share <- sapply(shares, function(s) {
  weighted.mean(fmli_reg[[s]], fmli_reg$FINLWT21)
})

# Step 2: elasticity = 1 + (slope / average share)
engel_slopes$elasticity <- round(1 + engel_slopes$slope / engel_slopes$mean_share, 2)

engel_slopes



#graohinh stuff
library(ggplot2)
library(tidyr)

engel_long_w <- engel_weighted |>
  pivot_longer(
    cols      = starts_with("avg_") & !avg_income,
    names_to  = "category",
    values_to = "share"
  ) |>
  mutate(category = recode(category,
                           avg_food_share      = "Food",
                           avg_housing_share   = "Housing",
                           avg_apparel_share   = "Apparel",
                           avg_transport_share = "Transportation",
                           avg_health_share    = "Health",
                           avg_entertain_share = "Entertainment",
                           avg_educ_share      = "Education"
  ))

p <- ggplot(engel_long_w, aes(x = avg_income, y = share, color = category)) +
  geom_line(linewidth = 1) +
  geom_point() +
  scale_x_continuous(labels = scales::dollar) +
  scale_y_continuous(labels = scales::percent) +
  labs(
    title    = "Engel Curves: Household Budget Share by Income",
    subtitle = "BLS Consumer Expenditure Survey, 2024 (survey-weighted)",
    x        = "Average Household Income",
    y        = "Share of Total Spending",
    color    = "Category"
  ) +
  theme_minimal()



# Statistically significant?

# Check: total survey weight in each file group
sum(is.na(fmli_reg$WTREP01))                       # should be 0
sum(fmli_reg$WTREP01) / sum(fmli_reg$FINLWT21)     # should be close to 1




library(survey)   

# Tell R about the weights and the 44 re-weighted versions
design <- svrepdesign(
  data = fmli_reg,
  weights = ~FINLWT21,
  repweights = "WTREP[0-9]+",
  type = "BRR",
  combined.weights = TRUE,
  mse = TRUE
)

# Re-run each regression with error bars
engel_se <- do.call(rbind, lapply(shares, function(s) {
  fit <- svyglm(reformulate("log_income", response = s), design = design)
  data.frame(category = s,
             slope = coef(fit)["log_income"],
             se    = SE(fit)["log_income"])
}))
rownames(engel_se) <- NULL

engel_se$mean_share <- engel_slopes$mean_share

# 95% confidence interval for the slope
tcrit <- qt(0.975, degf(design))
engel_se$ci_low  <- engel_se$slope - tcrit * engel_se$se
engel_se$ci_high <- engel_se$slope + tcrit * engel_se$se

# Translate into the units you report
engel_se$pts_per_doubling <- round(engel_se$slope * log(2) * 100, 2)
engel_se$pts_low  <- round(engel_se$ci_low  * log(2) * 100, 2)
engel_se$pts_high <- round(engel_se$ci_high * log(2) * 100, 2)

engel_se$elasticity <- round(1 + engel_se$slope / engel_se$mean_share, 2)
engel_se$elast_low  <- round(1 + engel_se$ci_low  / engel_se$mean_share, 2)
engel_se$elast_high <- round(1 + engel_se$ci_high / engel_se$mean_share, 2)

# Does the range cross zero?
engel_se$significant <- engel_se$ci_low > 0 | engel_se$ci_high < 0

engel_se[, c("category", "pts_per_doubling", "pts_low", "pts_high",
             "elasticity", "elast_low", "elast_high", "significant")]





ggsave("engel_curves.png", p, width = 9, height = 6, dpi = 300)
write_csv(engel_se, "engel_elasticities_with_ci.csv")
