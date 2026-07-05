# =====================================================================
# 03_rq1_quality.R
# RQ1 - qualidade percebida da documentacao gerada.
#  - analise de poder a posteriori
#  - teste de normalidade (Shapiro-Wilk)
#  - teste de homogeneidade de variancias (Fligner-Killeen)
#  - teste de Mann-Whitney U (ad-hoc vs predefinido)
#  - tamanho de efeito: Cohen's d (como no original) e Cliff's delta
#
# Retorna um data.frame com os resultados, util para salvar em results/.
# =====================================================================

# Tamanho de amostra necessario (por grupo) para poder = 0.8.
# Replica power_analysis() do notebook: d = (u1-u2)/dp_combinado,
# sample1 = predefinido, sample2 = ad-hoc.
required_sample_size <- function(s1, s2) {
  n1 <- sum(!is.na(s1)); n2 <- sum(!is.na(s2))
  v1 <- var(s1, na.rm = TRUE); v2 <- var(s2, na.rm = TRUE)
  pooled <- sqrt(((n1 - 1) * v1 + (n2 - 1) * v2) / (n1 + n2 - 2))
  d <- (mean(s1, na.rm = TRUE) - mean(s2, na.rm = TRUE)) / pooled
  if (abs(d) < 1e-9) return(0)   # efeito nulo -> indefinido (como no original)
  pwr.t.test(d = d, sig.level = 0.05, power = 0.8,
             type = "two.sample", alternative = "two.sided")$n
}

# Tabela de resultados (MWU + tamanhos de efeito) para um par de grupos.
quality_results <- function(adhoc, predefined, subgroup = "todos") {
  rows <- list()
  for (snip in c("snippet1", "snippet2")) {
    dims <- DIMS[[snip]]
    for (i in seq_along(dims)) {
      a <- adhoc[[dims[i]]]; p <- predefined[[dims[i]]]
      mwu <- wilcox.test(a, p, alternative = "two.sided",
                         exact = FALSE, correct = TRUE)
      cd  <- cliffs_delta(a, p)
      rows[[length(rows) + 1]] <- data.frame(
        subgrupo   = subgroup,
        snippet    = ifelse(snip == "snippet1", 1L, 2L),
        dimensao   = i,
        rotulo     = DIM_LABELS[i],
        media_adhoc      = round(mean(a, na.rm = TRUE), 2),
        media_predef     = round(mean(p, na.rm = TRUE), 2),
        mwu_W      = unname(mwu$statistic),
        p_valor    = mwu$p.value,
        cohens_d   = cohens_d(a, p),
        cliffs_delta = cd,
        cliff_interp = interpret_cliff(cd),
        stringsAsFactors = FALSE
      )
    }
  }
  do.call(rbind, rows)
}

run_rq1_quality <- function(groups) {
  adhoc <- groups$adhoc; predefined <- groups$predefined

  cat("======================================================\n")
  cat(" RQ1 - QUALIDADE DA DOCUMENTACAO\n")
  cat("======================================================\n\n")

  # ---- Analise de poder a posteriori ----
  cat("Tamanho de amostra necessario por grupo (poder = 0.8):\n")
  for (snip in c("snippet1", "snippet2")) {
    for (i in seq_along(DIMS[[snip]])) {
      col <- DIMS[[snip]][i]
      n <- required_sample_size(predefined[[col]], adhoc[[col]])
      cat(sprintf("  %s D%d (%s): %.2f\n",
                  ifelse(snip == "snippet1", "S1", "S2"), i, DIM_LABELS[i], n))
    }
  }
  cat("\n")

  # ---- Normalidade (Shapiro-Wilk) ----
  cat("Shapiro-Wilk (p < 0.05 -> rejeita normalidade):\n")
  any_normal <- FALSE
  for (grp_name in c("predefinido", "ad-hoc")) {
    df <- if (grp_name == "predefinido") predefined else adhoc
    for (snip in c("snippet1", "snippet2")) {
      for (i in seq_along(DIMS[[snip]])) {
        pv <- shapiro.test(df[[DIMS[[snip]][i]]])$p.value
        if (pv >= 0.05) any_normal <- TRUE
      }
    }
  }
  cat(sprintf("  Alguma amostra normal (p >= 0.05)? %s\n",
              ifelse(any_normal, "sim", "nao -> uso de teste nao parametrico (MWU)")))
  cat("\n")

  # ---- Homogeneidade de variancias (Fligner-Killeen) ----
  cat("Fligner-Killeen (p < 0.05 -> variancias diferentes):\n")
  for (snip in c("snippet1", "snippet2")) {
    for (i in seq_along(DIMS[[snip]])) {
      col <- DIMS[[snip]][i]
      x <- predefined[[col]]; y <- adhoc[[col]]
      pv <- fligner.test(list(x, y))$p.value
      flag <- ifelse(pv < 0.05, "  <- variancias diferentes", "")
      cat(sprintf("  %s D%d: p = %.4f%s\n",
                  ifelse(snip == "snippet1", "S1", "S2"), i, pv, flag))
    }
  }
  cat("\n")

  # ---- MWU + tamanhos de efeito (geral e por subgrupo) ----
  res_all   <- quality_results(adhoc, predefined, "todos")
  res_stud  <- quality_results(adhoc[is_student(adhoc), ],
                               predefined[is_student(predefined), ], "estudantes")
  res_prof  <- quality_results(adhoc[is_professional(adhoc), ],
                               predefined[is_professional(predefined), ], "profissionais")

  low_a  <- adhoc[adhoc[[COL$python]] %in% c(1, 2), ]
  low_p  <- predefined[predefined[[COL$python]] %in% c(1, 2), ]
  high_a <- adhoc[adhoc[[COL$python]] %in% c(3, 4, 5), ]
  high_p <- predefined[predefined[[COL$python]] %in% c(3, 4, 5), ]
  res_low  <- quality_results(low_a,  low_p,  "python_baixo")
  res_high <- quality_results(high_a, high_p, "python_alto")

  results <- rbind(res_all, res_stud, res_prof, res_low, res_high)

  cat("Mann-Whitney U + tamanhos de efeito (geral):\n")
  print_quality_table(res_all)
  cat("\nMann-Whitney U + tamanhos de efeito (estudantes):\n")
  print_quality_table(res_stud)
  cat("\nMann-Whitney U + tamanhos de efeito (profissionais):\n")
  print_quality_table(res_prof)
  cat("\n")

  invisible(results)
}

# Impressao compacta de uma tabela de resultados.
print_quality_table <- function(res) {
  for (k in seq_len(nrow(res))) {
    r <- res[k, ]
    sig <- ifelse(r$p_valor < 0.05, "*", " ")
    cat(sprintf("  S%d D%d %-20s media a/p %.2f/%.2f  p=%.4f%s  d=%.2f  cliff=%.3f (%s)\n",
                r$snippet, r$dimensao, r$rotulo,
                r$media_adhoc, r$media_predef, r$p_valor, sig,
                r$cohens_d, r$cliffs_delta, r$cliff_interp))
  }
}
