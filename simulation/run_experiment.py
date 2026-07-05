# Experimento: le personas.json, separa 25/25 e roda os dois grupos.
#   Grupo 1 (ABERTO): persona escreve um prompt ad-hoc, a doc e' gerada e a
#     propria persona avalia qualidade (6 dim) + 2 perguntas de compreensao.
#   Grupo 2 (PRONTO): a doc de cada prompt pronto (A e B) e' gerada uma vez
#     por funcao; cada persona avalia qualitativamente esse exemplo.
# Todos respondem um questionario de experiencia. Tokens/custo sao
# contabilizados por etapa, grupo e funcao. Saida: CSVs em sim_data/.
import argparse, csv, json, os, random, re, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from functions import FUNCTIONS
from personas import PREDEFINED_PROMPTS, EXPERIENCE_ITEMS
from providers import get_provider, estimate_cost, provider_for

DIMS = ["correcao_gramatical", "legibilidade", "info_faltante",
        "info_desnecessaria", "utilidade", "ajuda_compreensao"]

TOKENS = []  # registros {etapa, grupo, funcao, input, output}


def track(prov, system, user, temp, etapa, grupo, funcao):
    txt, u = prov.generate(system, user, temperature=temp)
    TOKENS.append({"etapa": etapa, "grupo": grupo, "funcao": funcao,
                   "input": u["input"], "output": u["output"]})
    return txt


def jload(raw):
    m = re.search(r"\{.*\}", raw, re.DOTALL)
    if not m:
        raise ValueError(f"JSON nao encontrado: {raw[:150]}")
    return json.loads(m.group(0))


# ---------- Grupo 1: ABERTO ----------
def author_prompt(prov, persona, func):
    user = ("Escreva um prompt curto, em ingles, pedindo a uma IA que gere "
            "documentacao para esta funcao Python. Responda APENAS com o "
            f"texto do prompt.\n\n{func['source']}")
    return track(prov, persona, user, 0.9, "autor", "aberto", func["id"])


def generate_doc(prov, prompt_text, func, grupo):
    system = "You are a coding assistant that writes code documentation."
    user = f"{prompt_text}\n\n{func['source']}"
    return track(prov, system, user, 0.7, "gerador", grupo, func["id"])


def evaluate_quality(prov, persona, func, doc):
    qs = "\n".join(f"{i+1}. {q['q']}" for i, q in enumerate(func["questions"]))
    system = persona + " Responda APENAS com JSON, sem texto extra."
    user = (f"Funcao:\n{func['source']}\n\nDocumentacao:\n{doc}\n\n"
            f"Avalie de 1 (pessimo) a 5 (otimo) e responda True/False usando "
            f"SOMENTE a documentacao.\nPerguntas:\n{qs}\n\n"
            f'JSON: {{"correcao_gramatical":int,"legibilidade":int,'
            f'"info_faltante":int,"info_desnecessaria":int,"utilidade":int,'
            f'"ajuda_compreensao":int,"respostas":[bool,bool]}}')
    return jload(track(prov, system, user, 0.0, "avaliador", "aberto", func["id"]))


# ---------- Grupo 2: PRONTO ----------
def qualitative_eval(prov, persona, func, prompt_label, example_doc):
    system = persona + " Responda APENAS com JSON, sem texto extra."
    user = (f"Funcao:\n{func['source']}\n\nUm prompt PRONTO foi usado para "
            f"documentar esta funcao. Exemplo do resultado:\n{example_doc}\n\n"
            f"Avalie de 1 (pessimo) a 5 (otimo) a QUALIDADE da documentacao "
            f"que esse prompt pronto produz.\n"
            f'JSON: {{"correcao_gramatical":int,"legibilidade":int,'
            f'"info_faltante":int,"info_desnecessaria":int,"utilidade":int,'
            f'"ajuda_compreensao":int}}')
    return jload(track(prov, system, user, 0.0, "avaliador", "pronto", func["id"]))


# ---------- Experiencia (todos) ----------
def experience(prov, persona, grupo):
    foco = ("escrever voce mesmo os prompts (ad-hoc)" if grupo == "aberto"
            else "usar prompts prontos, sem escrever nada")
    system = persona + " Responda APENAS com JSON, sem texto extra."
    user = (f"Pensando na experiencia de {foco} para documentar codigo com IA, "
            f"avalie de 1 a 5 e deixe um comentario curto.\n"
            f'JSON: {{"eficiencia":int,"clareza":int,"utilidade":int,'
            f'"satisfacao":int,"comentario":"..."}}')
    return jload(track(prov, system, user, 0.5, "experiencia", grupo, ""))


def write_csv(path, rows):
    if not rows:
        return
    with open(path, "w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=list(rows[0].keys()))
        w.writeheader(); w.writerows(rows)


def token_report(out, model):
    by = {}
    for r in TOKENS:
        k = (r["grupo"], r["funcao"])
        d = by.setdefault(k, {"input": 0, "output": 0})
        d["input"] += r["input"]; d["output"] += r["output"]
    rows = []
    for (grupo, funcao), d in sorted(by.items()):
        cost = estimate_cost(model, d["input"], d["output"])
        rows.append({"grupo": grupo, "funcao": funcao or "(experiencia)",
                     "tokens_entrada": d["input"], "tokens_saida": d["output"],
                     "custo_usd": round(cost, 6)})
    # totais por grupo
    for grupo in ("aberto", "pronto"):
        gi = sum(r["input"] for r in TOKENS if r["grupo"] == grupo)
        go = sum(r["output"] for r in TOKENS if r["grupo"] == grupo)
        rows.append({"grupo": grupo, "funcao": "TOTAL",
                     "tokens_entrada": gi, "tokens_saida": go,
                     "custo_usd": round(estimate_cost(model, gi, go), 6)})
    write_csv(os.path.join(out, "sim_tokens.csv"), rows)
    print("\n=== CUSTO DE TOKENS (ABERTO x PRONTO, por funcao) ===", file=sys.stderr)
    for r in rows:
        print(f"  {r['grupo']:7s} {r['funcao']:24s} in={r['tokens_entrada']:>7d} "
              f"out={r['tokens_saida']:>6d}  US$ {r['custo_usd']:.6f}", file=sys.stderr)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--model", default="claude-haiku-4-5")
    ap.add_argument("--personas", default="sim_data/personas.json")
    ap.add_argument("--all-functions", action="store_true",
                    help="usa as 5 funcoes (padrao: as 2 originais)")
    ap.add_argument("--seed", type=int, default=42)
    ap.add_argument("--out", default="sim_data")
    args = ap.parse_args()

    prov = get_provider(provider_for(args.model), args.model)
    rng = random.Random(args.seed)

    with open(args.personas, encoding="utf-8") as f:
        personas = json.load(f)
    rng.shuffle(personas)
    group1 = personas[:25]   # ABERTO
    group2 = personas[25:50] # PRONTO
    funcs = FUNCTIONS if args.all_functions else FUNCTIONS[:2]

    ratings, prompts, comp, exp = [], [], [], []

    # ----- Grupo 1: ABERTO -----
    for p in group1:
        sysmsg = p["description"]
        for func in funcs:
            ptext = author_prompt(prov, sysmsg, func)
            prompts.append({"participant": p["id"], "role": p["role"],
                            "function": func["id"],
                            "prompt": ptext.replace("\n", " ").strip(),
                            "n_words": len(ptext.split())})
            doc = generate_doc(prov, ptext, func, "aberto")
            ev = evaluate_quality(prov, sysmsg, func, doc)
            for dim in DIMS:
                ratings.append({"participant": p["id"], "role": p["role"],
                                "condition": "aberto", "function": func["id"],
                                "difficulty": func["difficulty"],
                                "dimension": dim, "rating": int(ev[dim])})
            correct = sum(1 for k, q in enumerate(func["questions"])
                          if bool(ev["respostas"][k]) == q["answer"])
            comp.append({"participant": p["id"], "role": p["role"],
                         "condition": "aberto", "function": func["id"],
                         "difficulty": func["difficulty"], "n_correct": correct,
                         "n_questions": len(func["questions"])})
        e = experience(prov, sysmsg, "aberto")
        exp.append({"participant": p["id"], "role": p["role"], "condition": "aberto",
                    **{k: int(e[k]) for k in EXPERIENCE_ITEMS},
                    "comentario": e.get("comentario", "")})
        print(f"  G1/aberto participante {p['id']:2d} ok", file=sys.stderr)

    # ----- Grupo 2: PRONTO (exemplos gerados UMA vez) -----
    examples = {}
    for func in funcs:
        for label, tmpl in PREDEFINED_PROMPTS.items():
            doc = track(prov, "You are a coding assistant.",
                        tmpl + func["source"], 0.2, "exemplo", "pronto", func["id"])
            examples[(func["id"], label)] = doc

    for p in group2:
        sysmsg = p["description"]
        for func in funcs:
            for label in PREDEFINED_PROMPTS:
                ev = qualitative_eval(prov, sysmsg, func, label,
                                      examples[(func["id"], label)])
                for dim in DIMS:
                    ratings.append({"participant": p["id"], "role": p["role"],
                                    "condition": label, "function": func["id"],
                                    "difficulty": func["difficulty"],
                                    "dimension": dim, "rating": int(ev[dim])})
        e = experience(prov, sysmsg, "pronto")
        exp.append({"participant": p["id"], "role": p["role"], "condition": "pronto",
                    **{k: int(e[k]) for k in EXPERIENCE_ITEMS},
                    "comentario": e.get("comentario", "")})
        print(f"  G2/pronto participante {p['id']:2d} ok", file=sys.stderr)

    os.makedirs(args.out, exist_ok=True)
    write_csv(os.path.join(args.out, "sim_ratings.csv"), ratings)
    write_csv(os.path.join(args.out, "sim_prompts.csv"), prompts)
    write_csv(os.path.join(args.out, "sim_comprehension.csv"), comp)
    write_csv(os.path.join(args.out, "sim_experience.csv"), exp)
    token_report(args.out, args.model)
    print(f"\nCSVs em {args.out}/  (modelo: {args.model})", file=sys.stderr)


if __name__ == "__main__":
    main()
