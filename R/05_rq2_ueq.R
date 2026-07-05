# =====================================================================
# 05_rq2_ueq.R
# RQ2 - tamanhos de efeito (Cohen's d) das seis escalas do UEQ.
#
# As medias, desvios e tamanhos de grupo vem da ferramenta oficial de
# analise do UEQ (arquivos Excel em results/RQ2/UEQ/ do pacote original).
# Aqui sao reproduzidos como entradas resumidas, exatamente como no
# notebook original (funcao cohens_d_ueq).
# Ordem das colunas: media_adhoc, dp_adhoc, n_adhoc, media_predef, dp_predef, n_predef
# =====================================================================

UEQ_DATA <- list(
  todos = list(
    n = c(25, 25),
    scales = rbind(
      Attractiveness = c(1.01, 1.14, 1.99, 0.63),
      Efficiency     = c(0.70, 1.19, 1.98, 0.67),
      Perspicuity    = c(1.25, 1.14, 1.87, 0.47),
      Dependability  = c(1.05, 1.05, 1.84, 0.79),
      Stimulation    = c(0.82, 1.13, 1.62, 0.83),
      Novelty        = c(1.10, 1.15, 1.18, 0.92)
    )
  ),
  estudantes = list(
    n = c(15, 15),
    scales = rbind(
      Attractiveness = c(0.64, 1.14, 1.94, 0.65),
      Efficiency     = c(0.42, 1.00, 2.12, 0.68),
      Perspicuity    = c(1.33, 0.74, 1.98, 0.27),
      Dependability  = c(0.85, 1.15, 1.95, 0.87),
      Stimulation    = c(0.60, 1.23, 1.60, 0.88),
      Novelty        = c(0.92, 1.31, 1.18, 0.85)
    )
  ),
  profissionais = list(
    n = c(10, 10),
    scales = rbind(
      Attractiveness = c(1.55, 0.94, 2.05, 0.64),
      Efficiency     = c(1.13, 1.38, 1.78, 0.64),
      Perspicuity    = c(1.13, 0.58, 1.70, 0.65),
      Dependability  = c(1.35, 0.83, 1.68, 0.68),
      Stimulation    = c(1.15, 0.93, 1.65, 0.78),
      Novelty        = c(1.38, 0.84, 1.18, 1.06)
    )
  )
)

run_rq2_ueq <- function() {
  cat("======================================================\n")
  cat(" RQ2 - TAMANHOS DE EFEITO DO UEQ (Cohen's d)\n")
  cat("======================================================\n\n")

  results <- list()
  for (subgroup in names(UEQ_DATA)) {
    entry <- UEQ_DATA[[subgroup]]
    n_adhoc <- entry$n[1]; n_predef <- entry$n[2]
    cat(sprintf("--- %s (n ad-hoc = %d, n predef = %d) ---\n",
                subgroup, n_adhoc, n_predef))
    for (scale in rownames(entry$scales)) {
      v <- entry$scales[scale, ]
      d <- cohens_d_ueq(v[1], v[2], n_adhoc, v[3], v[4], n_predef)
      cat(sprintf("  %-14s d = %.2f\n", scale, d))
      results[[length(results) + 1]] <- data.frame(
        subgrupo = subgroup, escala = scale, cohens_d = d,
        stringsAsFactors = FALSE
      )
    }
    cat("\n")
  }
  invisible(do.call(rbind, results))
}
