"""Volta o Alicerce desta máquina à tela de cadastro, guardando uma cópia dos dados.

Só renomeia o banco, não apaga nada; para voltar atrás, feche o app e devolva o nome
alicerce.db à cópia. O app instalado e o "rps start" usam o mesmo banco: o reset vale
para os dois.
"""

import os
from datetime import datetime
from pathlib import Path

from project import fail


def main() -> None:
    # Mesma pasta de defaultDatabaseFile, no alicerce_data.
    app_data = os.environ.get("APPDATA")
    if not app_data:
        fail("Por enquanto o Alicerce só guarda dados no Windows.")

    database = Path(app_data) / "Alicerce" / "alicerce.db"
    if not database.exists():
        print(f"Nada para resetar: não há banco em {database}")
        return

    backup = Path(f"{database}.bak-{datetime.now():%Y%m%d-%H%M%S}")
    try:
        # O banco vai primeiro: com o app aberto o Windows recusa a mudança de nome, e
        # nada foi alterado ainda.
        database.rename(backup)
    except PermissionError:
        fail("Não deu para mover o banco. Feche o Alicerce e rode: rps reset-data")

    # Os arquivos auxiliares do SQLite guardam gravações pendentes: acompanham o banco.
    for suffix in ("-journal", "-wal", "-shm"):
        auxiliary = Path(f"{database}{suffix}")
        if auxiliary.exists():
            auxiliary.rename(f"{backup}{suffix}")
    print(f"Pronto: o app vai abrir na tela de cadastro.\nCópia dos dados: {backup}")


if __name__ == "__main__":
    main()
