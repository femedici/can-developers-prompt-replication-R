# Fase 1 -- gera 50 personas (30 estudantes, 20 profissionais) e salva em
# personas.json. Cada persona tem atributos controlados + descricao em
# linguagem natural usada como system prompt do participante.
import argparse, json, os, random, re, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from personas import sample_attributes, generation_messages
from providers import get_provider, estimate_cost, provider_for


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--model", default="claude-haiku-4-5")
    ap.add_argument("--seed", type=int, default=42)
    ap.add_argument("--out", default="sim_data/personas.json")
    args = ap.parse_args()

    prov = get_provider(provider_for(args.model), args.model)
    rng = random.Random(args.seed)

    profiles = sample_attributes(rng)
    tin = tout = 0
    for p in profiles:
        system, user = generation_messages(p)
        raw, usage = prov.generate(system, user, temperature=0.8)
        tin += usage["input"]; tout += usage["output"]
        m = re.search(r"\{.*\}", raw, re.DOTALL)
        p["description"] = json.loads(m.group(0))["description"] if m else ""
        print(f"  persona {p['id']:2d} ({p['role']}) ok", file=sys.stderr)

    os.makedirs(os.path.dirname(args.out), exist_ok=True)
    with open(args.out, "w", encoding="utf-8") as f:
        json.dump(profiles, f, ensure_ascii=False, indent=2)

    cost = estimate_cost(args.model, tin, tout)
    print(f"\n{len(profiles)} personas salvas em {args.out}", file=sys.stderr)
    print(f"Tokens geracao de personas: in={tin} out={tout}  US$ {cost:.6f}",
          file=sys.stderr)


if __name__ == "__main__":
    main()
