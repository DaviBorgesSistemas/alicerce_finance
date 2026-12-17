"""Verificação completa antes de entregar, com uma linha por etapa.

Só mostra o log de uma etapa quando ela falha, e roda todas mesmo que uma falhe.
"""

import time

from project import APP_FOLDER, CORE_FOLDER, DATA_FOLDER, fail, run_quietly

MAX_LOG_LINES = 40

# (nome, pasta, comando)
STEPS = (
    ("dependências", ".", "flutter pub get"),
    # O código do drift (*.g.dart) não vai para o git.
    ("código do drift", DATA_FOLDER, "dart run build_runner build"),
    # Arquivo fora do padrão reprova em vez de ser reescrito em silêncio.
    ("formato", ".", "dart format --output=none --set-exit-if-changed ."),
    ("análise dos pacotes", ".", "dart analyze packages"),
    ("análise do app", APP_FOLDER, "flutter analyze"),
    ("testes do core", CORE_FOLDER, "dart test --reporter failures-only"),
    ("testes do data", DATA_FOLDER, "dart test --reporter failures-only"),
    ("testes do app", APP_FOLDER, "flutter test --reporter failures-only"),
)


def run_step(name: str, folder: str, command: str) -> bool:
    """Roda a etapa, imprime o resultado e diz se ela passou."""
    started_at = time.monotonic()
    result = run_quietly(folder, command)
    seconds = round(time.monotonic() - started_at)
    has_passed = result.returncode == 0
    print(f"{'OK    ' if has_passed else 'FALHOU'}  {name} ({seconds}s)")
    if not has_passed:
        for line in result.stdout.splitlines()[-MAX_LOG_LINES:]:
            print(f"        {line}")
    return has_passed


if __name__ == "__main__":
    results = [run_step(*step) for step in STEPS]
    failure_count = results.count(False)
    if failure_count > 0:
        fail(f"\n{failure_count} etapa(s) falharam.")
    print("\nTudo certo.")
