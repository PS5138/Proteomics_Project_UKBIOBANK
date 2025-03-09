# Fit LASSO multinomial regression on training_select (50%)
set.seed(123)
protein_lasso <- cv.glmnet(X_train, Y_train, family = "binomial", alpha = 1)
lasso_plot_filename <- "/rds/general/user/jc7524/home/TDSII/lasso_plot_train_select.png"
png(filename = lasso_plot_filename, width = 800, height = 600)
plot(protein_lasso)
dev.off()

# Select lambda value using 1 standard error rule
best_lambda <- protein_lasso$lambda.1se

# Fit final model using selected lambda
lasso_model <- glmnet(X_train, Y_train, family = "binomial", alpha = 1, lambda = best_lambda)

# Gather all beta coef for lamda min 1se, removing model intercepts 
table(coef(lasso_model)[-1]!=0)
beta_lasso_model <- coef(lasso_model)[-1]
names(beta_lasso_model) <- rownames(coef(lasso_model))[-1]

beta_lasso_plot_filename <- "/rds/general/user/jc7524/home/TDSII/beta_sorted.png"
beta_nonzero <- beta_lasso_model[beta_lasso_model != 0]
beta_sorted <- sort(beta_nonzero, decreasing = TRUE)  # Sorting in ascending order
png(filename = beta_lasso_plot_filename, width = 800, height = 600)
plot(beta_sorted, type = 'h', col='navy', lwd=3, xaxt='n', xlab='', ylab=expression(beta_sorted))
axis(side = 1, at = 1:length(beta_sorted), labels = names(beta_sorted), las=2)
title(main="Cluster 0 Lasso Coefficients")
abline(h=0, lty=2)
dev.off()