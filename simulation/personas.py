# Atributos das personas, prompt de geracao, prompts predefinidos e
# questionario de experiencia. 50 personas (30 estudantes, 20 profissionais)
# geradas a partir de atributos controlados -- mesma composicao do original.
import random

N_STUDENTS = 30
N_PROFESSIONALS = 20

PERSONALITIES = [
    "impaciente e direto, quer resolver rapido",
    "cauteloso e detalhista, revisa tudo",
    "curioso e experimentador",
    "pragmatico, foca no que funciona",
    "perfeccionista, incomoda-se com texto mal escrito",
    "comunicativo, gosta de explicar",
    "cetico, desconfia de respostas automaticas",
    "ansioso, insegure sobre o proprio conhecimento",
]
EDU_QUALITY = ["baixa", "media", "alta"]


def sample_attributes(rng):
    # Gera os 50 perfis com atributos controlados (sem chamar LLM).
    profiles = []
    pid = 0
    for role, n in (("estudante", N_STUDENTS), ("profissional", N_PROFESSIONALS)):
        for _ in range(n):
            pid += 1
            if role == "estudante":
                dev_level = rng.choices([1, 2, 3], weights=[3, 4, 3])[0]
                edu = rng.choices(EDU_QUALITY, weights=[2, 5, 3])[0]
                crit = rng.choices([1, 2, 3, 4], weights=[2, 4, 3, 1])[0]
            else:
                dev_level = rng.choices([3, 4, 5], weights=[3, 4, 3])[0]
                edu = rng.choices(EDU_QUALITY, weights=[1, 4, 5])[0]
                crit = rng.choices([2, 3, 4, 5], weights=[1, 3, 4, 2])[0]
            profiles.append({
                "id": pid, "role": role, "dev_level": dev_level,
                "educational_quality": edu,
                "personality": rng.choice(PERSONALITIES),
                "critical_thinking": crit,
            })
    return profiles


def generation_messages(profile):
    # Pede uma descricao em 1a pessoa integrando os atributos do perfil.
    system = ("Voce cria perfis realistas de participantes para um estudo de "
              "engenharia de software. Responda APENAS com JSON.")
    user = (
        f"Crie a descricao de um participante com estes atributos:\n"
        f"- papel: {profile['role']}\n"
        f"- nivel de desenvolvedor (1-5): {profile['dev_level']}\n"
        f"- qualidade educacional: {profile['educational_quality']}\n"
        f"- personalidade: {profile['personality']}\n"
        f"- pensamento critico (1-5): {profile['critical_thinking']}\n\n"
        f"Escreva uma descricao em 2-3 frases, em 1a pessoa, que sera usada "
        f"como system prompt desse participante. Reflita o nivel e a "
        f"personalidade no jeito de escrever.\n"
        f'JSON exato: {{"description": "..."}}'
    )
    return system, user


# Prompt ABERTO: gerado dinamicamente a partir da persona (run_experiment.py).

# Prompt PRONTO A: few-shot (igual ao estudo original).
PREDEFINED_A = (
    "For the following prompt, take into account these input/output pairs "
    "of functions and corresponding appropriate comments.\n\n"
    "Function example:\n"
    "def elapsed_tid(cls, reference, new):\n"
    "    time_difference = new.toTimestamp() - reference.toTimestamp()\n"
    "    return np.int64(time_difference * 1.0e6 // cls._period)\n"
    "Comment example:\n"
    '"""\n'
    "Calculate the elapsed trainId between reference and newest timestamp\n"
    ":param reference: the reference timestamp\n"
    ":param new: the new timestamp\n"
    ":returns: elapsed trainId's between reference and new timestamp\n"
    '"""\n\n'
    "Now generate a docstring for the following function:\n"
)

# Prompt PRONTO B: instrucional/estruturado (variacao adicionada na replicacao).
PREDEFINED_B = (
    "Generate a concise Google-style docstring for the following Python "
    "function. Follow exactly this structure:\n"
    "1) one-line summary; 2) 'Args:' with each parameter and type; "
    "3) 'Returns:' with type and meaning; 4) 'Raises:' only if it can raise.\n"
    "Do not restate the code line by line. Keep it under 8 lines.\n"
    "Function:\n"
)

PREDEFINED_PROMPTS = {"predefinido_a": PREDEFINED_A, "predefinido_b": PREDEFINED_B}

# Questionario de experiencia (Likert 1-5 + pergunta aberta).
EXPERIENCE_ITEMS = ["eficiencia", "clareza", "utilidade", "satisfacao"]
