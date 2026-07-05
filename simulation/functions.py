# Funcoes-tarefa do experimento.
# As 2 primeiras sao as do estudo original (Kruse et al., 2024); as demais
# adicionam codigo mais complexo (recursao, janela deslizante, decorator).
# Cada funcao tem 2 perguntas True/False com gabarito para medir compreensao.

FUNCTIONS = [
    {
        "id": "string_from_vector_bool",
        "difficulty": "facil",
        "source": '''def string_from_vector_bool(data):
    return ",".join(str(int(i)) for i in data)''',
        "questions": [
            {"q": "A funcao retorna uma string.", "answer": True},
            {"q": "A funcao modifica a lista de entrada no lugar.", "answer": False},
        ],
    },
    {
        "id": "_parse_date",
        "difficulty": "medio",
        "source": '''def _parse_date(date):
    if date is None:
        date = Timestamp()
    if isinstance(date, Timestamp):
        date = date.toLocal()
    d = dateutil.parser.parse(date)
    if d.tzinfo is None:
        d = d.replace(tzinfo=dateutil.tz.tzlocal())
    return d.astimezone(dateutil.tz.tzutc()).replace(tzinfo=None).isoformat()''',
        "questions": [
            {"q": "A funcao converte a data para o fuso UTC.", "answer": True},
            {"q": "Se 'date' for None, a funcao lanca uma excecao.", "answer": False},
        ],
    },
    {
        "id": "flatten_dict",
        "difficulty": "dificil",
        "source": '''def flatten_dict(d, parent_key="", sep="."):
    items = []
    for k, v in d.items():
        new_key = f"{parent_key}{sep}{k}" if parent_key else k
        if isinstance(v, dict):
            items.extend(flatten_dict(v, new_key, sep=sep).items())
        else:
            items.append((new_key, v))
    return dict(items)''',
        "questions": [
            {"q": "A funcao usa recursao para tratar dicionarios aninhados.", "answer": True},
            {"q": "As chaves resultantes nunca contem o separador.", "answer": False},
        ],
    },
    {
        "id": "max_sliding_window",
        "difficulty": "dificil",
        "source": '''def max_sliding_window(nums, k):
    from collections import deque
    dq, out = deque(), []
    for i, n in enumerate(nums):
        while dq and nums[dq[-1]] <= n:
            dq.pop()
        dq.append(i)
        if dq[0] == i - k:
            dq.popleft()
        if i >= k - 1:
            out.append(nums[dq[0]])
    return out''',
        "questions": [
            {"q": "A funcao retorna o maximo de cada janela de tamanho k.", "answer": True},
            {"q": "A complexidade de tempo e O(n*k).", "answer": False},
        ],
    },
    {
        "id": "retry_with_backoff",
        "difficulty": "dificil",
        "source": '''def retry_with_backoff(max_attempts=3, base_delay=0.5):
    def decorator(func):
        def wrapper(*args, **kwargs):
            delay = base_delay
            for attempt in range(1, max_attempts + 1):
                try:
                    return func(*args, **kwargs)
                except Exception:
                    if attempt == max_attempts:
                        raise
                    time.sleep(delay)
                    delay *= 2
        return wrapper
    return decorator''',
        "questions": [
            {"q": "O atraso entre tentativas dobra a cada falha.", "answer": True},
            {"q": "A funcao engole a excecao e nunca a relanca.", "answer": False},
        ],
    },
]
