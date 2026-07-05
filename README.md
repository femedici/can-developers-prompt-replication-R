# Pacote de Replicação em R — *Can Developers Prompt?* (ICSME 2024)

Reimplementação em **R** da análise estatística do experimento controlado de
Kruse, Puhlfürß & Maalej, *"Can Developers Prompt? A Controlled Experiment for
Code Documentation Generation"* (40th IEEE ICSME, 2024).

O estudo original disponibiliza a análise em um Jupyter Notebook (Python). Este
pacote porta essa análise para scripts R, mantendo os mesmos dados brutos e
produzindo os mesmos resultados, de modo que a pesquisa seja **transparente e
reprodutível**.

---

## Como executar

Requer **R ≥ 4.0** e dois pacotes do CRAN:

```r
install.packages(c("readr", "pwr"))
```

A partir da raiz deste projeto (a pasta que contém `data/` e `R/`):

```bash
Rscript run_all.R
```

O script imprime toda a análise no terminal e grava duas tabelas de resultados
em `results/`:

- `rq1_quality_results.csv` — testes de Mann-Whitney U e tamanhos de efeito por
  snippet, dimensão e subgrupo;
- `rq2_ueq_effect_sizes.csv` — tamanhos de efeito (Cohen's d) das escalas do UEQ.

---

## Estrutura

```
.
├── run_all.R                 # executa toda a análise
├── R/
│   ├── 00_helpers.R          # leitura, recodificação e tamanhos de efeito
│   ├── 01_demographics.R     # ocupação, experiência em Python e VS Code
│   ├── 02_rq1_prompts.R      # padrões e nº de palavras dos prompts ad-hoc
│   ├── 03_rq1_quality.R      # poder, normalidade, variância, MWU, efeito
│   ├── 04_rq1_comprehension.R# compreensão do código (escala e True/False)
│   └── 05_rq2_ueq.R          # tamanhos de efeito do UEQ
├── data/
│   ├── results-adhoc-group.csv
│   ├── results-predefined-group.csv
│   └── individual_prompt_frequencies.csv
├── appendix/
│   ├── test_functions.py     # funções Python documentadas no experimento
│   └── few_shots.txt         # exemplos do prompt predefinido (few-shot)
├── results/                  # gerado por run_all.R
└── LICENSE.md
```

---

## O que é reproduzido

| Etapa | Método | Script |
|-------|--------|--------|
| Demografia | médias, desvios e contagens | `01_demographics.R` |
| RQ1 — prompts | nº de palavras e padrões | `02_rq1_prompts.R` |
| RQ1 — poder | análise a posteriori (`pwr.t.test`) | `03_rq1_quality.R` |
| RQ1 — normalidade | Shapiro-Wilk | `03_rq1_quality.R` |
| RQ1 — variâncias | Fligner-Killeen | `03_rq1_quality.R` |
| RQ1 — comparação | Mann-Whitney U | `03_rq1_quality.R` |
| RQ1 — tamanho de efeito | Cohen's d e Cliff's δ | `03_rq1_quality.R` |
| RQ1 — compreensão | escala e acertos True/False | `04_rq1_comprehension.R` |
| RQ2 — UEQ | Cohen's d das 6 escalas | `05_rq2_ueq.R` |

Os valores produzidos por estes scripts coincidem com os do notebook original
(p-valores de Mann-Whitney U, Cohen's d, Shapiro-Wilk, Fligner-Killeen, tamanhos
de amostra da análise de poder e tamanhos de efeito do UEQ).

### Codificação das respostas

Os CSVs guardam as respostas como códigos (`AO01`, `AO02`, …) em vez de
inteiros. A recodificação para a escala 1–5 segue exatamente o notebook
original: a maioria das colunas usa a ordem invertida do LimeSurvey
(`AO01→1, AO05→2, AO04→3, AO03→4, AO02→5`) e um conjunto específico de colunas
usa a ordem linear (`AO01→1 … AO07→7`). Ver `is_exceptional()` em
`R/00_helpers.R`.

---

## Nota sobre a medida de tamanho de efeito (Cohen's d × Cliff's δ)

O material do estudo anuncia **Cliff's delta** como medida de tamanho de efeito
(com limiar de "grande relevância" em δ ≥ 0,8). No entanto, o código de análise
original calcula **Cohen's d** — em que 0,8 é justamente o limiar de efeito
"grande". Ou seja, o número reportado é um Cohen's d, e o limiar 0,8 pertence a
Cohen's d, não a Cliff's δ (cujo limiar para efeito grande é ≈ 0,474, segundo
Romano et al., 2006).

Para manter a fidelidade e ao mesmo tempo tornar isso explícito, este pacote:

1. **reproduz o Cohen's d** com a mesma definição do original (coluna
   `cohens_d` em `results/rq1_quality_results.csv`), batendo com os números
   publicados; e
2. **acrescenta o Cliff's δ** corretamente calculado (colunas `cliffs_delta` e
   `cliff_interp`), como medida não paramétrica mais adequada a dados ordinais
   (Likert) — coerente com os testes de Mann-Whitney U usados no estudo.

Exemplo: na legibilidade do snippet 1, o Cohen's d é 0,82 (atinge o limiar 0,8
de Cohen), mas o Cliff's δ correspondente é ≈ −0,42 (efeito "médio"). As duas
medidas não são intercambiáveis e a distinção altera a leitura de "relevância
prática" de algumas dimensões.

---

## Proveniência e licença

- **Artigo:** Kruse, Puhlfürß, Maalej. *Can Developers Prompt? A Controlled
  Experiment for Code Documentation Generation.* IEEE ICSME 2024.
- **Pacote original** (dados brutos, notebook Python, extensão do VS Code,
  questionário): disponível no Zenodo, mantido pelos autores.
- Os dados em `data/` e os arquivos em `appendix/` são reproduzidos do pacote
  original. A reimplementação em R é original deste trabalho.

Licença: ver `LICENSE.md`.
