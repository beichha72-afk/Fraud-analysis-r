fraud <- read.csv("creditcard.csv")
getwd()
list.files()
dim(fraud)
head(fraud)
str(fraud)
writeLines(c("*.csv", "data/", ".Rhistory", ".RData", ".Rproj.user/", ".DS_Store"), ".gitignore")
list.files(all.files = TRUE)
install.packages("tidyverse")
library(tidyverse)
fraud %>%
group_by(Class) %>%
summarise(n = n())

fraud %>%
group_by(Class) %>%
summarise(n = n()) %>%
mutate(percentage = n / sum(n) * 100)

fraud %>%
group_by(Class) %>%
summarise(count = n(), mean_amount = mean(Amount), median_amount = median(Amount), max_amount = max(Amount))
ggplot(fraud, aes(x = Amount, fill = factor(Class))) +
geom_histogram(bins = 50) +
facet_wrap(~ Class, scales = "free_y") +
labs(title = "Transaction Amount Distribution: Fraud vs Legit",
x = "Amount", fill = "Class")

ggplot(fraud, aes(x = Amount, fill = factor(Class))) +
geom_histogram(bins = 50) +
facet_wrap(~ Class, scales = "free_y") +
coord_cartesian(xlim = c(0, 500)) +
labs(title = "Transaction Amount Distribution: Fraud vs Legit (under $500)",
x = "Amount", fill = "Class")
ggsave("amount_distribution.png", width = 8, height = 5)

fraud %>%
filter(Class == 1) %>%
ggplot(aes(x = Amount)) +
geom_histogram(binwidth = 2, fill = "#1f9e89") +
coord_cartesian(xlim = c(0, 100)) +
labs(title = "Fraud Transaction Amounts (under $100)",
subtitle = "Fine bins reveal the sub-$10 concentration",
x = "Amount", y = "Count")

fraud <- fraud %>%
mutate(hour = (Time / 3600) %% 24)

fraud %>%
filter(Class == 1) %>%
ggplot(aes(x = hour)) +
geom_histogram(binwidth = 1, fill = "#d1495b") +
labs(title = "Fraud Transactions by Hour of Day",
x = "Hour (0-23)", y = "Fraud count")


fraud %>%
mutate(hour_bucket = floor(hour)) %>%
group_by(hour_bucket) %>%
summarise(
total = n(),
fraud_count = sum(Class),
fraud_rate = sum(Class) / n() * 100
) %>%
print(n = 24)

install.packages("tidymodels")
library(tidymodels)

fraud <- fraud %>%
  mutate(hour = (Time / 3600) %% 24,
         Class = factor(Class, levels = c("0", "1")))

set.seed(42)
fraud_split <- initial_split(fraud, prop = 0.8, strata = Class)
fraud_train <- training(fraud_split)
fraud_test  <- testing(fraud_split)

str(fraud_train$Class)

log_reg_spec <- logistic_reg() %>%
  set_engine("glm") %>%
  set_mode("classification")

fraud_recipe <- recipe(Class ~ ., data = fraud_train) %>%
  step_rm(Time) %>%
  step_normalize(all_numeric_predictors())

fraud_workflow <- workflow() %>%
  add_recipe(fraud_recipe) %>%
  add_model(log_reg_spec)

fraud_fit <- fraud_workflow %>%
  fit(data = fraud_train)

fraud_fit

fraud_preds <- fraud_fit %>%
  predict(fraud_test) %>%
  bind_cols(predict(fraud_fit, fraud_test, type = "prob")) %>%
  bind_cols(fraud_test %>% select(Class))

fraud_preds %>%
  conf_mat(truth = Class, estimate = .pred_class)

fraud_preds %>%
  metrics(truth = Class, estimate = .pred_class)

fraud_preds %>%
  precision(truth = Class, estimate = .pred_class, event_level = "second")

fraud_preds %>%
  recall(truth = Class, estimate = .pred_class, event_level = "second")

fraud_preds %>%
  mutate(.pred_custom = factor(if_else(.pred_1 > 0.1, "1", "0"), levels = c("0", "1"))) %>%
  conf_mat(truth = Class, estimate = .pred_custom)

thresholds <- seq(0.005, 0.9, by = 0.005)

threshold_results <- map_dfr(thresholds, function(t) {
  preds <- fraud_preds %>%
    mutate(.pred_custom = factor(if_else(.pred_1 > t, "1", "0"), levels = c("0", "1")))
  
  tibble(
    threshold = t,
    precision = precision_vec(preds$Class, preds$.pred_custom, event_level = "second"),
    recall    = recall_vec(preds$Class, preds$.pred_custom, event_level = "second"),
    f1        = f_meas_vec(preds$Class, preds$.pred_custom, event_level = "second"),
    flagged   = sum(preds$.pred_custom == "1")
  )
})

threshold_results %>% print(n = 20)

threshold_results %>%
  pivot_longer(c(precision, recall, f1), names_to = "metric", values_to = "value") %>%
  ggplot(aes(x = threshold, y = value, color = metric)) +
  geom_line(linewidth = 1) +
  labs(title = "Precision, recall, and F1 across classification thresholds",
       x = "Threshold", y = "Value")

threshold_results %>% slice_max(f1, n = 5)