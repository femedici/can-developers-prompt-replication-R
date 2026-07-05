# =====================================================================
# 04_rq1_comprehension.R
# RQ1 - compreensao do codigo: autoavaliacao (escala) antes de usar a
# ferramenta e acertos nas perguntas True/False antes e depois da
# ferramenta, alem da contagem de "informacao insuficiente" (NEI = 3).
# =====================================================================

run_rq1_comprehension <- function(groups) {
  adhoc <- groups$adhoc; predefined <- groups$predefined

  cat("======================================================\n")
  cat(" RQ1 - COMPREENSAO DO CODIGO\n")
  cat("======================================================\n\n")

  ms <- function(df, mask, col) {
    v <- df[[col]][mask]
    sprintf("%.2f (%.2f)", mean(v, na.rm = TRUE), sd(v, na.rm = TRUE))
  }
  all_mask <- function(df) rep(TRUE, nrow(df))

  cat("Autoavaliacao da compreensao ANTES da ferramenta - media (dp):\n")
  for (s in c("snippet1", "snippet2")) {
    col <- COL$understanding[[s]]
    cat(sprintf("  %s | predef todos: %s | adhoc todos: %s\n",
                toupper(s), ms(predefined, all_mask(predefined), col),
                ms(adhoc, all_mask(adhoc), col)))
    cat(sprintf("         | predef estud.: %s | adhoc estud.: %s\n",
                ms(predefined, is_student(predefined), col),
                ms(adhoc, is_student(adhoc), col)))
    cat(sprintf("         | predef profis: %s | adhoc profis: %s\n",
                ms(predefined, is_professional(predefined), col),
                ms(adhoc, is_professional(adhoc), col)))
  }
  cat("\n")

  # Acertos antes / depois (contagem de respostas corretas)
  correct_counts <- function(df, item) {
    q <- COMPREHENSION[[item]]
    before <- sum(df[[q$before]] == q$correct, na.rm = TRUE)
    after  <- sum(df[[q$after]]  == q$correct, na.rm = TRUE)
    c(before = before, after = after)
  }

  cat("Acertos nas perguntas True/False (antes / depois da ferramenta):\n")
  for (item in names(COMPREHENSION)) {
    cp <- correct_counts(predefined, item)
    ca <- correct_counts(adhoc, item)
    cat(sprintf("  %s | predef: %d / %d | adhoc: %d / %d\n",
                toupper(item), cp["before"], cp["after"],
                ca["before"], ca["after"]))
  }
  cat("\n")

  # "Informacao insuficiente" (codigo NEI = 3) antes/depois
  nei_counts <- function(df, item) {
    q <- COMPREHENSION[[item]]
    c(before = sum(df[[q$before]] == 3, na.rm = TRUE),
      after  = sum(df[[q$after]]  == 3, na.rm = TRUE))
  }
  cat("Respostas 'informacao insuficiente' (NEI) (antes / depois):\n")
  for (item in names(COMPREHENSION)) {
    np <- nei_counts(predefined, item); na <- nei_counts(adhoc, item)
    cat(sprintf("  %s | predef: %d / %d | adhoc: %d / %d\n",
                toupper(item), np["before"], np["after"],
                na["before"], na["after"]))
  }
  cat("\n")
}
