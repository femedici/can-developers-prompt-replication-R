# Analisa os dados do experimento in-silico (sim_data/).
# Rode a partir da raiz do projeto, depois de gerar os dados:
#     python3 simulation/generate_personas.py --model claude-haiku-4-5
#     python3 simulation/run_experiment.py    --model claude-haiku-4-5
#     Rscript run_simulation_analysis.R
if (!dir.exists("sim_data"))
  stop("Pasta sim_data/ nao encontrada. Rode simulation/run_simulation.py primeiro.")
source("R/06_simulation_analysis.R")
run_simulation_analysis()
