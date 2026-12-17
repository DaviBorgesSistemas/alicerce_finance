"""Funções usadas pelos outros scripts: pastas do projeto e comandos do Flutter."""

import shutil
import subprocess
import sys
from pathlib import Path
from typing import NoReturn

REPOSITORY_ROOT = Path(__file__).resolve().parent.parent
APP_FOLDER = "apps/alicerce_app"
CORE_FOLDER = "packages/alicerce_core"
DATA_FOLDER = "packages/alicerce_data"

# Com a saída redirecionada, o Python guardaria as linhas e elas sairiam depois das do
# Flutter; e um símbolo fora da tabela do terminal derrubaria o script.
sys.stdout.reconfigure(line_buffering=True, errors="replace")


def fail(message: str) -> NoReturn:
    """Mostra a mensagem e encerra o script com erro."""
    sys.exit(message)


def fvm_command(command: str) -> list[str]:
    """A linha de comando de `command` ("flutter pub get") com o Flutter do projeto."""
    fvm = shutil.which("fvm")
    if fvm is None:
        fail("O fvm não está instalado. Rode: dart pub global activate fvm")
    return [fvm, *command.split()]


def run_quietly(folder: str, command: str) -> subprocess.CompletedProcess[str]:
    """Roda numa pasta do projeto sem mostrar nada; a saída vem no resultado."""
    return subprocess.run(
        fvm_command(command),
        cwd=REPOSITORY_ROOT / folder,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        encoding="utf-8",
        errors="replace",
    )
