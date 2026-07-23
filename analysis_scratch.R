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
