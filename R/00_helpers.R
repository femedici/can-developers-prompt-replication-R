# =====================================================================
# 00_helpers.R
# Funcoes de apoio: carregamento dos dados, recodificacao das respostas
# (codigos AOxx -> inteiros) e medidas de tamanho de efeito.
#
# Replicacao em R do notebook original "evaluation.ipynb"
# (Kruse, Puhlfuerss & Maalej, ICSME 2024).
# =====================================================================

suppressPackageStartupMessages({
  library(readr)   # leitura robusta de CSV (campos de texto com aspas/virgulas)
  library(pwr)     # analise de poder (pwr.t.test)
})

# Caminho da pasta de dados (relativo a raiz do projeto)
DATA_DIR <- "data"

# ---------------------------------------------------------------------
# Mapeamentos de codigos de resposta -> inteiros
# ---------------------------------------------------------------------
# A maioria das colunas (escalas Likert invertidas no LimeSurvey) usa
# esta ordem; ver ../survey/SurveyChoices.pdf no pacote original.
MAP_MOST <- c(AO01 = 1, AO05 = 2, AO04 = 3, AO03 = 4, AO02 = 5)

# Algumas colunas foram gravadas na ordem linear AO01..AO07.
MAP_LINEAR <- c(AO01 = 1, AO02 = 2, AO03 = 3, AO04 = 4,
                AO05 = 5, AO06 = 6, AO07 = 7)

# Colunas que usam o mapeamento linear (excecoes).
EXCEPTIONAL_COLS <- c(
  "G01Q02[SQ001]", "G01Q03[SQ001]", "G02Q04[SQ001]", "G03Q11[SQ001]",
  "G02Q15", "G02Q16", "G03Q17", "G03Q18",
  "G06Q33[SQ001]", "G06Q34", "G06Q35", "G07Q38", "G07Q39"
)

# Uma coluna e' excepcional se esta' na lista acima OU comeca com "G04"
# (com excecao de G04Q13 e G04Q14).
is_exceptional <- function(col) {
  col %in% EXCEPTIONAL_COLS ||
    (startsWith(col, "G04") && !(col %in% c("G04Q13", "G04Q14")))
}

# Uma coluna so' e' recodificada se TODOS os valores nao-vazios forem
# codigos no formato "AOxx" (assim ignoramos colunas de texto livre).
is_valid_column <- function(x) {
  vals <- unique(x[!is.na(x) & x != ""])
  length(vals) > 0 && all(grepl("^AO[0-9]+$", vals))
}

# ---------------------------------------------------------------------
# Leitura e recodificacao de um grupo
# ---------------------------------------------------------------------
read_group <- function(filename) {
  path <- file.path(DATA_DIR, filename)
  df <- as.data.frame(
    read_csv(path, col_types = cols(.default = "c"), show_col_types = FALSE),
    check.names = FALSE
  )

  for (col in names(df)) {
    if (col == "G01Q01") next               # ocupacao: tratada a parte
    if (!is_valid_column(df[[col]])) next    # pula colunas de texto

    mapping <- if (is_exceptional(col)) MAP_LINEAR else MAP_MOST
    df[[col]] <- unname(mapping[df[[col]]])
  }
  df
}

# Carrega ambos os grupos ja recodificados.
load_groups <- function() {
  list(
    adhoc      = read_group("results-adhoc-group.csv"),
    predefined = read_group("results-predefined-group.csv")
  )
}

# ---------------------------------------------------------------------
# Constantes de colunas (nomes "amigaveis" -> codigos LimeSurvey)
# ---------------------------------------------------------------------
COL <- list(
  occupation = "G01Q01",
  python     = "G01Q02[SQ001]",
  vs_code    = "G01Q03[SQ001]",
  understanding = c(snippet1 = "G02Q04[SQ001]", snippet2 = "G06Q33[SQ001]")
)

# 6 dimensoes de qualidade por snippet
# 1 correcao gramatical, 2 legibilidade, 3 info faltante,
# 4 info desnecessaria, 5 utilidade, 6 ajuda na compreensao
DIMS <- list(
  snippet1 = c("G03Q06[SQ001]", "G03Q07[SQ001]", "G03Q08[SQ001]",
               "G03Q09[SQ001]", "G03Q10[SQ001]", "G03Q11[SQ001]"),
  snippet2 = c("G07Q40[SQ001]", "G07Q41[SQ001]", "G07Q42[SQ001]",
               "G07Q43[SQ001]", "G07Q44[SQ001]", "G07Q45[SQ001]")
)

DIM_LABELS <- c("correcao gramatical", "legibilidade", "info faltante",
                "info desnecessaria", "utilidade", "ajuda na compreensao")

# Perguntas True/False de compreensao (codigo -> resposta correta)
# antes e depois de usar a ferramenta
COMPREHENSION <- list(
  s1q1 = list(before = "G02Q15", after = "G03Q17", correct = 2),
  s1q2 = list(before = "G02Q16", after = "G03Q18", correct = 1),
  s2q1 = list(before = "G06Q34", after = "G07Q38", correct = 1),
  s2q2 = list(before = "G06Q35", after = "G07Q39", correct = 2)
)

# ---------------------------------------------------------------------
# Tamanhos de efeito
# ---------------------------------------------------------------------

# Cohen's d (mesma definicao do notebook original: sd amostral, ddof=1,
# valor absoluto, arredondado a 2 casas).
cohens_d <- function(group1, group2) {
  m1 <- mean(group1, na.rm = TRUE); m2 <- mean(group2, na.rm = TRUE)
  s1 <- sd(group1, na.rm = TRUE);   s2 <- sd(group2, na.rm = TRUE)
  n1 <- sum(!is.na(group1));        n2 <- sum(!is.na(group2))
  pooled <- sqrt(((n1 - 1) * s1^2 + (n2 - 1) * s2^2) / (n1 + n2 - 2))
  if (is.na(pooled) || pooled == 0) return(NA_real_)
  round(abs(m1 - m2) / pooled, 2)
}

# Cohen's d a partir de estatisticas resumidas (usado para o UEQ).
cohens_d_ueq <- function(mean1, std1, len1, mean2, std2, len2) {
  pooled <- sqrt(((len1 - 1) * std1^2 + (len2 - 1) * std2^2) /
                   (len1 + len2 - 2))
  round(abs(mean1 - mean2) / pooled, 2)
}

# Cliff's delta (NAO estava no notebook original).
# Incluido aqui porque o artigo/relatorio anuncia Cliff's delta como
# medida de tamanho de efeito, mas o codigo original calculava Cohen's d.
# delta = ( #(x>y) - #(x<y) ) / (n1 * n2),  no intervalo [-1, 1].
cliffs_delta <- function(group1, group2) {
  x <- group1[!is.na(group1)]; y <- group2[!is.na(group2)]
  if (length(x) == 0 || length(y) == 0) return(NA_real_)
  greater <- sum(outer(x, y, ">"))
  less    <- sum(outer(x, y, "<"))
  round((greater - less) / (length(x) * length(y)), 3)
}

# Interpretacao do Cliff's delta (limiares de Romano et al., 2006).
interpret_cliff <- function(delta) {
  a <- abs(delta)
  if (is.na(a)) return("NA")
  if (a < 0.147) "desprezivel"
  else if (a < 0.330) "pequeno"
  else if (a < 0.474) "medio"
  else "grande"
}

# Recodifica a ocupacao para rotulos legiveis.
OCCUPATION_LABELS <- c(
  AO01 = "Software Engineer", AO02 = "Data Scientist",
  AO03 = "Student", AO04 = "Researcher"
)
occupation_label <- function(x) {
  out <- OCCUPATION_LABELS[x]
  out[is.na(out)] <- "Other"
  unname(out)
}

# Mascaras de subgrupos
is_student      <- function(df) df[[COL$occupation]] == "AO03"
is_professional <- function(df) df[[COL$occupation]] != "AO03"
