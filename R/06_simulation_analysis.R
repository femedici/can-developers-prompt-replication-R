# =====================================================================
# 06_simulation_analysis.R
# Analise do experimento in-silico (Claude).
#  - qualidade: ABERTO x PRONTO_A x PRONTO_B (MWU + Cohen's d + Cliff's d)
#  - palavras dos prompts ad-hoc por papel (estudante/profissional)
#  - compreensao (grupo aberto) por dificuldade
#  - experiencia: ABERTO x PRONTO (4 itens Likert)
#  - custo de tokens ABERTO x PRONTO (de sim_tokens.csv)
#
# ATENCAO: descreve o comportamento do MODELO, nao de humanos.
# =====================================================================
suppressPackageStartupMessages(library(readr))
source("R/00_helpers.R")  # cohens_d / cliffs_delta / interpret_cliff

SIM_DIR <- "sim_data"
DIM_ORDER <- c("correcao_gramatical", "legibilidade", "info_faltante",
               "info_desnecessaria", "utilidade", "ajuda_compreensao")

rd <- function(f) {
  p <- file.path(SIM_DIR, f)
  if (!file.exists(p)) return(NULL)
  as.data.frame(read_csv(p, show_col_types = FALSE))
}

compare <- function(ratings, a, b) {
  rows <- list()
  cat(sprintf("--- %s  x  %s ---\n", a, b))
  for (dim in DIM_ORDER) {
    x <- ratings$rating[ratings$condition == a & ratings$dimension == dim]
    y <- ratings$rating[ratings$condition == b & ratings$dimension == dim]
    if (length(x) < 2 || length(y) < 2) next
    pv <- suppressWarnings(wilcox.test(x, y, exact = FALSE, correct = TRUE)$p.value)
    cd <- cliffs_delta(x, y)
    star <- if (!is.na(pv) && pv < 0.05) "*" else " "
    pstr <- if (is.na(pv)) "  NA  " else sprintf("%.4f", pv)
    cat(sprintf("  %-20s media %.2f/%.2f  p=%s%s  d=%.2f  cliff=%.3f (%s)\n",
                dim, mean(x), mean(y), pstr, star,
                cohens_d(x, y), cd, interpret_cliff(cd)))
    rows[[length(rows)+1]] <- data.frame(cond_a=a, cond_b=b, dimensao=dim,
      media_a=round(mean(x),2), media_b=round(mean(y),2), p_valor=pv,
      cohens_d=cohens_d(x,y), cliffs_delta=cd,
      cliff_interp=interpret_cliff(cd), stringsAsFactors=FALSE)
  }
  cat("\n"); if (length(rows)) do.call(rbind, rows) else NULL
}

run_simulation_analysis <- function() {
  ratings <- rd("sim_ratings.csv"); prompts <- rd("sim_prompts.csv")
  comp <- rd("sim_comprehension.csv"); exp <- rd("sim_experience.csv")
  tok <- rd("sim_tokens.csv")

  cat("======================================================\n")
  cat(" EXPERIMENTO IN-SILICO -- Claude (aberto x pronto A/B)\n")
  cat("======================================================\n")
  cat(sprintf("Participantes-bot: %d | condicoes: %s\n\n",
              length(unique(ratings$participant)),
              paste(unique(ratings$condition), collapse = ", ")))

  cat("== RQ1: QUALIDADE PERCEBIDA ==\n")
  res <- rbind(
    compare(ratings, "aberto", "predefinido_a"),
    compare(ratings, "aberto", "predefinido_b"),
    compare(ratings, "predefinido_a", "predefinido_b"))

  # palavras dos prompts ad-hoc por papel
  if (!is.null(prompts)) {
    cat("== Nº de palavras dos prompts ad-hoc (grupo aberto), por papel ==\n")
    for (r in unique(prompts$role)) {
      w <- prompts$n_words[prompts$role == r]
      cat(sprintf("  %-13s n=%d  media=%.2f  dp=%.2f\n", r, length(w), mean(w), sd(w)))
    }
    cat("\n")
  }

  # compreensao (grupo aberto)
  if (!is.null(comp)) {
    cat("== Compreensao (grupo aberto): acerto por dificuldade ==\n")
    comp$taxa <- comp$n_correct / comp$n_questions
    agg <- aggregate(taxa ~ difficulty, data = comp, FUN = mean)
    for (i in seq_len(nrow(agg)))
      cat(sprintf("  %-10s %.0f%%\n", agg$difficulty[i], 100*agg$taxa[i]))
    cat("\n")
  }

  # experiencia aberto x pronto
  if (!is.null(exp)) {
    cat("== RQ2: EXPERIENCIA (aberto x pronto), itens Likert 1-5 ==\n")
    items <- c("eficiencia", "clareza", "utilidade", "satisfacao")
    for (it in items) {
      a <- exp[[it]][exp$condition == "aberto"]
      b <- exp[[it]][exp$condition == "pronto"]
      pv <- suppressWarnings(wilcox.test(a, b, exact = FALSE, correct = TRUE)$p.value)
      cd <- cliffs_delta(a, b)
      cat(sprintf("  %-12s aberto %.2f / pronto %.2f  p=%s  cliff=%.3f (%s)\n",
                  it, mean(a), mean(b),
                  ifelse(is.na(pv), "NA", sprintf("%.4f", pv)),
                  cd, interpret_cliff(cd)))
    }
    cat("\n")
  }

  # custo de tokens
  if (!is.null(tok)) {
    cat("== CUSTO DE TOKENS: ABERTO x PRONTO ==\n")
    tt <- tok[tok$funcao == "TOTAL", ]
    for (i in seq_len(nrow(tt)))
      cat(sprintf("  %-7s entrada=%d  saida=%d  US$ %.6f\n",
                  tt$grupo[i], tt$tokens_entrada[i], tt$tokens_saida[i],
                  tt$custo_usd[i]))
    cat("  (detalhe por funcao em sim_data/sim_tokens.csv)\n\n")
  }

  dir.create("results", showWarnings = FALSE)
  if (!is.null(res)) write.csv(res, "results/simulation_results.csv", row.names = FALSE)
  cat("Resultados salvos em results/simulation_results.csv\n")
  invisible(res)
}
