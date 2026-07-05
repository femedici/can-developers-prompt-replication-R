# =====================================================================
# 01_demographics.R
# Dados demograficos: ocupacao, experiencia em Python e em VS Code,
# para os grupos completos e por subgrupo (estudantes / profissionais).
# =====================================================================

run_demographics <- function(groups) {
  adhoc <- groups$adhoc; predefined <- groups$predefined

  cat("======================================================\n")
  cat(" DADOS DEMOGRAFICOS\n")
  cat("======================================================\n\n")

  # ---- Distribuicao das notas de experiencia (1..5) ----
  rating_table <- function(df, col) {
    factor_vals <- factor(df[[col]], levels = 1:5)
    table(factor_vals)
  }

  cat("Experiencia em VS Code (contagem de notas) -- predefinido:\n")
  print(rating_table(predefined, COL$vs_code))
  cat("Experiencia em VS Code (contagem de notas) -- ad-hoc:\n")
  print(rating_table(adhoc, COL$vs_code))
  cat(sprintf("VS Code  predefinido  media (dp): %.2f (%.4f)\n",
              mean(predefined[[COL$vs_code]], na.rm = TRUE),
              sd(predefined[[COL$vs_code]], na.rm = TRUE)))
  cat(sprintf("VS Code  ad-hoc       media (dp): %.2f (%.4f)\n\n",
              mean(adhoc[[COL$vs_code]], na.rm = TRUE),
              sd(adhoc[[COL$vs_code]], na.rm = TRUE)))

  cat("Experiencia em Python (contagem de notas) -- predefinido:\n")
  print(rating_table(predefined, COL$python))
  cat("Experiencia em Python (contagem de notas) -- ad-hoc:\n")
  print(rating_table(adhoc, COL$python))
  cat(sprintf("Python   predefinido  media (dp): %.2f (%.4f)\n",
              mean(predefined[[COL$python]], na.rm = TRUE),
              sd(predefined[[COL$python]], na.rm = TRUE)))
  cat(sprintf("Python   ad-hoc       media (dp): %.2f (%.4f)\n\n",
              mean(adhoc[[COL$python]], na.rm = TRUE),
              sd(adhoc[[COL$python]], na.rm = TRUE)))

  # ---- Ocupacao ----
  cat("Ocupacao -- grupo predefinido:\n")
  print(sort(table(occupation_label(predefined[[COL$occupation]])),
             decreasing = TRUE))
  cat("Ocupacao -- grupo ad-hoc:\n")
  print(sort(table(occupation_label(adhoc[[COL$occupation]])),
             decreasing = TRUE))
  cat("\n")

  # ---- Subgrupos: estudantes x profissionais ----
  subgroup_stats <- function(df, mask, col) {
    v <- df[[col]][mask]
    sprintf("%.2f (%.2f)", mean(v, na.rm = TRUE), sd(v, na.rm = TRUE))
  }

  cat("Estudantes  ad-hoc      VS Code:", subgroup_stats(adhoc, is_student(adhoc), COL$vs_code),
      " Python:", subgroup_stats(adhoc, is_student(adhoc), COL$python), "\n")
  cat("Estudantes  predefinido VS Code:", subgroup_stats(predefined, is_student(predefined), COL$vs_code),
      " Python:", subgroup_stats(predefined, is_student(predefined), COL$python), "\n")
  cat("Profis.     ad-hoc      VS Code:", subgroup_stats(adhoc, is_professional(adhoc), COL$vs_code),
      " Python:", subgroup_stats(adhoc, is_professional(adhoc), COL$python), "\n")
  cat("Profis.     predefinido VS Code:", subgroup_stats(predefined, is_professional(predefined), COL$vs_code),
      " Python:", subgroup_stats(predefined, is_professional(predefined), COL$python), "\n\n")
}
