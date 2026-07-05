# =====================================================================
# run_all.R
# Executa toda a analise de replicacao e grava os resultados tabulares
# em results/. Rode a partir da raiz do projeto:
#
#     Rscript run_all.R
#
# Dependencias (CRAN): readr, pwr
#     install.packages(c("readr", "pwr"))
# =====================================================================

# Garante execucao a partir da raiz do projeto (onde estao data/ e R/).
if (!dir.exists("data") || !dir.exists("R")) {
  stop("Rode este script a partir da raiz do projeto (pasta que contem data/ e R/).")
}

source("R/00_helpers.R")
source("R/01_demographics.R")
source("R/02_rq1_prompts.R")
source("R/03_rq1_quality.R")
source("R/04_rq1_comprehension.R")
source("R/05_rq2_ueq.R")

dir.create("results", showWarnings = FALSE)

groups <- load_groups()

run_demographics(groups)
run_rq1_prompts()
quality_results_df <- run_rq1_quality(groups)
run_rq1_comprehension(groups)
ueq_results_df <- run_rq2_ueq()

# Salva tabelas de resultados para conferencia/reuso.
write.csv(quality_results_df, "results/rq1_quality_results.csv", row.names = FALSE)
write.csv(ueq_results_df,     "results/rq2_ueq_effect_sizes.csv", row.names = FALSE)

cat("Resultados tabulares salvos em results/:\n")
cat("  - rq1_quality_results.csv\n")
cat("  - rq2_ueq_effect_sizes.csv\n")
