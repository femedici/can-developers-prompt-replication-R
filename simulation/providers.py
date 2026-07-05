# Provedores de LLM com contagem de tokens.
# generate(system, user, temperature) -> (texto, {"input", "output"})
import os
from pathlib import Path

# Carrega .env da pasta simulation/ se existir
_env_file = Path(__file__).parent / ".env"
if _env_file.exists():
    for _line in _env_file.read_text().splitlines():
        _line = _line.strip()
        if _line and not _line.startswith("#") and "=" in _line:
            _k, _v = _line.split("=", 1)
            os.environ.setdefault(_k.strip(), _v.strip())

# Preco em USD por 1 MILHAO de tokens (tabela da Anthropic, jun/2026).
PRICING = {
    "claude-haiku-4-5":      {"input": 1.00, "output": 5.00},
    "claude-sonnet-4-6":     {"input": 3.00, "output": 15.00},
    "claude-opus-4-8":       {"input": 5.00, "output": 25.00},
    "mock":                  {"input": 0.0,  "output": 0.0},
}


class MockProvider:
    # Provedor falso para testar sem API; gera notas variadas (seed do conteudo).
    name = "mock"

    def __init__(self, model="mock"):
        self.model = model

    def generate(self, system, user, temperature=0.7):
        import random as _r
        rng = _r.Random(hash(user) & 0xFFFFFFFF)
        if '"description"' in user:
            txt = '{"description": "Sou um participante mock para teste."}'
        elif '"correcao_gramatical"' in user:
            r = lambda: rng.randint(2, 5)
            resp = "[true,false]"
            extra = f',"respostas":{resp}' if '"respostas"' in user else ""
            txt = ('{"correcao_gramatical":%d,"legibilidade":%d,'
                   '"info_faltante":%d,"info_desnecessaria":%d,"utilidade":%d,'
                   '"ajuda_compreensao":%d%s}' % (r(), r(), r(), r(), r(), r(), extra))
        elif '"eficiencia"' in user:
            r = lambda: rng.randint(2, 5)
            txt = ('{"eficiencia":%d,"clareza":%d,"utilidade":%d,'
                   '"satisfacao":%d,"comentario":"comentario mock"}'
                   % (r(), r(), r(), r()))
        elif "Responda APENAS com o texto do prompt" in user:
            n = rng.randint(3, 10)
            txt = " ".join(["Write"] + ["a"] * (n - 2) + ["docstring"])
        else:
            txt = '"""Mock docstring: descreve a funcao e seus parametros."""'
        usage = {"input": len(system + user) // 4, "output": len(txt) // 4}
        return txt, usage


class AnthropicProvider:
    # Claude via SDK 'anthropic'; chave em ANTHROPIC_API_KEY (.env ou ambiente).
    name = "anthropic"

    def __init__(self, model="claude-haiku-4-5"):
        import anthropic
        self.model = model
        self.client = anthropic.Anthropic(api_key=os.environ["ANTHROPIC_API_KEY"])

    def generate(self, system, user, temperature=0.7):
        import time
        import anthropic
        for attempt in range(8):
            try:
                resp = self.client.messages.create(
                    model=self.model,
                    max_tokens=1024,
                    temperature=temperature,
                    system=system,
                    messages=[{"role": "user", "content": user}],
                )
                break
            except anthropic.RateLimitError:
                wait = 60 * (2 ** attempt) if attempt < 3 else 120
                print(f"  [rate limit Claude] aguardando {wait}s...", flush=True)
                time.sleep(wait)
            except anthropic.APIStatusError as e:
                if e.status_code and e.status_code >= 500:
                    wait = min(5 * (2 ** attempt), 120)
                    print(f"  [servidor Claude {e.status_code}] aguardando {wait}s...", flush=True)
                    time.sleep(wait)
                else:
                    raise
        else:
            raise RuntimeError("Claude: esgotadas as tentativas (rate limit / servidor)")
        txt = "".join(b.text for b in resp.content if b.type == "text").strip()
        usage = {"input": resp.usage.input_tokens, "output": resp.usage.output_tokens}
        return txt, usage


# modelo -> provedor (pelo prefixo do nome do modelo)
def provider_for(model):
    if model == "mock":
        return "mock"
    if model.startswith("claude"):
        return "anthropic"
    raise ValueError(f"Nao sei qual provedor usar para o modelo: {model}")


def get_provider(name, model=None):
    name = name.lower()
    if name == "mock":
        return MockProvider()
    if name == "anthropic":
        return AnthropicProvider(model or "claude-haiku-4-5")
    raise ValueError(f"Provedor desconhecido: {name}")


def estimate_cost(model, input_tokens, output_tokens):
    p = PRICING.get(model, {"input": 0.0, "output": 0.0})
    return (input_tokens / 1e6) * p["input"] + (output_tokens / 1e6) * p["output"]
