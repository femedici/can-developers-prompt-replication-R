# Experimento in-silico — participantes sintéticos com Claude

Réplica do *Can Developers Prompt?* com os 50 participantes **simulados por
IA**. Não é replicação do estudo humano: mede o comportamento do modelo.

## Fases
**Fase 1 — gerar personas** (`generate_personas.py`): cria 50 perfis
distintos (30 estudantes / 20 profissionais), cada um com nível de
desenvolvedor, qualidade educacional, personalidade e pensamento crítico.
Os atributos são controlados no código; a descrição em linguagem natural é
gerada pelo modelo. Saída: `sim_data/personas.json`.

**Fases 2–5 — rodar experimento** (`run_experiment.py`):
- separa 25/25 aleatoriamente;
- **Grupo 1 (ABERTO)**: cada persona escreve um prompt ad-hoc, a doc é gerada
  e a persona avalia qualidade (6 dimensões) + responde True/False;
- **Grupo 2 (PRONTO)**: *não gera doc por participante*. Um exemplo de doc é
  gerado **uma vez** por função × prompt pronto (A e B); cada persona reage
  qualitativamente a esse exemplo, avaliando a qualidade do que o prompt
  pronto produz;
- **todos os 50** respondem um questionário de experiência (4 itens Likert +
  comentário aberto);
- **custo de tokens** é contabilizado por etapa, grupo e função.

Dois prompts prontos: `predefinido_a` (few-shot, como no original) e
`predefinido_b` (instrucional/estruturado, criado por nós).

## Funções
Por padrão usa as **2 funções originais**. `--all-functions` ativa também as
3 complexas (recursão, janela deslizante, decorator) definidas em
`functions.py`.

## Como rodar
```bash
pip install -r simulation/requirements.txt
# coloque a ANTHROPIC_API_KEY em simulation/.env (NUNCA versionar)

# teste sem gastar API:
python3 simulation/generate_personas.py --model mock
python3 simulation/run_experiment.py    --model mock

# experimento real (claude-haiku-4-5 e' o default, mais barato):
python3 simulation/generate_personas.py --model claude-haiku-4-5
python3 simulation/run_experiment.py    --model claude-haiku-4-5
Rscript run_simulation_analysis.R
```
Modelos disponiveis: `claude-haiku-4-5` (mais barato), `claude-sonnet-4-6`,
`claude-opus-4-8`.
Antes de rodar pra valer, faça um piloto barato (ex.: edite para poucos
participantes) e confira `sim_data/sim_tokens.csv` para estimar o custo total.

## Saídas (sim_data/)
`personas.json`, `sim_ratings.csv`, `sim_prompts.csv`, `sim_comprehension.csv`,
`sim_experience.csv`, `sim_tokens.csv`.

## Ameaças à validade (declarar no relatório)
- **Juiz = gerador** (mesmo Claude) → *self-preference bias*.
- Grupo 2 avalia **um exemplo canônico** do prompt pronto, não a própria saída
  — reduz custo, mas muda a natureza do julgamento de qualidade.
- Persona é artifício de prompt, não expertise real.
- Resultados valem para o modelo/versão testado, não para humanos.
- O custo "pronto" é menor porque a geração é amortizada (1 exemplo reusado);
  o "aberto" gera por participante — esse é justamente o achado de custo.
