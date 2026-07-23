```
Credit Card Fraud: Exploratory Analysis in R

An exploratory data analysis of 284,807 credit card transactions, written in R, answering a single question: what distinguishes fraudulent transactions from legitimate ones?
The deliverable is a reproducible R Markdown report. Every table and figure regenerates from the code in the document - knitting the .Rmd reproduces the full analysis from the raw data.

Key findings:
- Fraud is extremely rare — 0.17% of transactions (492 of 284,807).
  This is the defining fact of the dataset and it shapes everything else.
  A model that simply predicted "not fraud" for every transaction would be 99.83% accurate while catching zero fraud, which makes accuracy a meaningless metric here.
  Evaluation has to rest on precision and recall instead. This rarity is also the structural reason real fraud and AML monitoring systems operate with high false-positive rates.

- Most fraud is very small.
  The median fraudulent transaction is $9.25, against a median of $22 for legitimate transactions - despite fraud having a higher mean ($122 vs $88).
  That gap between mean and median indicates a heavily right-skewed distribution: a handful of large frauds inflate the average while the bulk of fraud sits under $10.
  The pattern is consistent with card-testing, where a stolen card is validated with a trivial charge before larger attempts.
  Notably, the largest transactions in the dataset are all legitimate.

- Fraud rate spikes overnight, but raw counts hide it.
  Hours 1–4 show fraud rates of 6–10x the baseline, peaking at 1.71% in hour 2 - roughly ten times the 0.17% overall rate.
  Critically, this only appears when measuring the fraud rate rather than the fraud count: overnight hours have the lowest transaction volume in the dataset, so raw counts understate them, while busy daytime hours produce high fraud counts at rates at or below baseline.
  Comparing hour 2 (3,328 transactions, 57 fraud, 1.71%) against hour 11 (16,856 transactions, 53 fraud, 0.31%) makes the distinction concrete - near-identical counts, radically different risk.


Method notes:
Two methodological points drove the findings above and are worth stating explicitly:

- Median over mean on skewed data.
  Reporting only the mean fraud amount ($122) would have given the false impression that fraud skews large. The median exposed the opposite.

- Rate over count when volume varies.
  The initial fraud-by-hour histogram suggested a daytime concentration.
  Normalising to a rate showed that concentration was purely a volume artifact, and that the real signal was overnight.

Limitations:
- Small fraud sample.
  492 fraud events spread across 24 hours averages ~20 per hour,
  so hourly rates are volatile - a single fraudster's spree could move an hour's rate materially.
  The overnight pattern is directionally consistent with the "cardholders are asleep" hypothesis but rests on a modest sample.
  
- One unexplained anomaly.
  Hour 11 shows a fraud rate of 0.31%, roughly double baseline and out of line with its neighbours (hour 10: 0.05%, hour 12: 0.11%).
  It does not fit the overnight pattern and may reflect a burst of related fraud rather than a time-of-day effect. Flagged rather than explained away.

- Anonymous features.
  Variables V1–V28 are PCA components produced to protect cardholder privacy, so they carry no interpretable meaning.
  This analysis is therefore limited to Time, Amount, and the fraud label.
  A feature-separation analysis across V1–V28 would be a natural extension.

-  Two-day window.
  The data covers roughly two days of transactions, so day-of-week and seasonal effects cannot be assessed.

Tech:
R, tidyverse (dplyr for wrangling, ggplot2 for visualisation), R Markdown for the report.

Dataset
1. Download creditcard.csv from the Credit Card Fraud Detection dataset on Kaggle.
2. Place creditcard.csv in the project root.
3. Open Fraud-analysis-r.Rproj in RStudio and knit fraud_analysis.Rmd.

fraud_analysis.html is the rendered report if you'd rather just read the output.

Files

fraud_analysis.Rmd — the analysis report (source)
fraud_analysis.html — the knitted report
analysis_scratch.R — exploratory console work that preceded the report

ADDED: Jul 23rd 2026
Predictive modeling
Following the exploratory analysis, a logistic regression classifier was fit to predict fraud,
using tidymodels for the full pipeline (stratified splitting, preprocessing recipe, workflow, and evaluation).

Approach:
The data was split 80/20 with stratification on the fraud label, preserving the 0.17% class balance in both halves.
Without stratification, random assignment of 492 rare events could easily leave too few frauds in the test set to measure recall reliably.
The test set contains 93 fraud cases, and every recall figure below rests on that sample.

Preprocessing was defined as a recipe rather than applied ad hoc:
raw Time was dropped (it is an index of seconds elapsed, not a property of the transaction,
and the interpretable hour was already derived from it), and all numeric predictors were normalized so coefficients would be comparable across features spanning very different scales.
Critically, the recipe learns its transformations from training data only and applies those stored values to the test set - preventing test-set information from leaking into the training transformation.

The default threshold is the wrong one:
At the conventional 0.5 cutoff, the model achieved 83.8% precision and 61.3% recall, catching 57 of 93 frauds while missing 36.

Accuracy was 99.92%. A null model predicting "legitimate" for every transaction scores 99.84%.
All that modeling bought 0.08 percentage points of accuracy while allowing 36 frauds through undetected.
An empirical confirmation of the point raised in the exploratory analysis, that accuracy is meaningless at this base rate.
(Cohen's kappa, which corrects for chance agreement, came in at 0.708, far below accuracy, and a more honest summary.)

The reason for the conservatism is the threshold itself. Logistic regression outputs a probability per transaction; converting that to a label requires a cutoff,
and 0.5 is inherited convention rather than a fitted parameter.
At a 0.17% base rate, demanding greater than 50% confidence is a severe bar, and many genuinely suspicious transactions fall below it.

21 additional frauds caught for 33 additional alerts and the model itself never changed.
This is the most transferable finding of the project: a classifier's default threshold is a convention, not a result, and on heavily imbalanced data it is usually the wrong one.
```
