# =====================================================================
# 02_rq1_prompts.R
# RQ1 - padroes nos prompts ad-hoc: estatisticas de numero de palavras
# por prompt e frequencia dos padroes identificados, por grupo
# (estudantes / profissionais) e por snippet.
# =====================================================================

run_rq1_prompts <- function() {
  prompts <- as.data.frame(
    read_delim(file.path(DATA_DIR, "individual_prompt_frequencies.csv"),
               delim = ";", col_types = cols(.default = "c"),
               show_col_types = FALSE),
    check.names = FALSE
  )
  prompts$Snippet <- as.integer(prompts$Snippet)

  cat("======================================================\n")
  cat(" RQ1 - PADROES NOS PROMPTS AD-HOC\n")
  cat("======================================================\n\n")

  word_count_stats <- function(df, title) {
    n_words <- vapply(strsplit(trimws(df$Prompt), "\\s+"), length, integer(1))
    cat(title, "\n")
    cat(sprintf("  N prompts: %d | Min: %d | Max: %d | Media: %.2f | Dp: %.2f\n",
                length(n_words), min(n_words), max(n_words),
                mean(n_words), sd(n_words)))
    shortest <- df$Prompt[which.min(n_words)]
    longest  <- df$Prompt[which.max(n_words)]
    cat(sprintf("  Mais curto (%d): %s\n", min(n_words), shortest))
    cat(sprintf("  Mais longo (%d): %s\n\n", max(n_words), longest))
  }

  for (grp in c("Student", "Professional")) {
    sub <- prompts[prompts$Group == grp, ]
    word_count_stats(sub, sprintf("%s - todos os snippets:", grp))
    word_count_stats(sub[sub$Snippet == 1, ], sprintf("%s - snippet 1:", grp))
    word_count_stats(sub[sub$Snippet == 2, ], sprintf("%s - snippet 2:", grp))
  }

  cat("Padroes de prompt - estudantes:\n")
  print(sort(table(prompts$Pattern[prompts$Group == "Student"]), decreasing = TRUE))
  cat("\nPadroes de prompt - profissionais:\n")
  print(sort(table(prompts$Pattern[prompts$Group == "Professional"]), decreasing = TRUE))
  cat("\n")
}
