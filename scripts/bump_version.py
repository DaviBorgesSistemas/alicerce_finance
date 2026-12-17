"""Aumenta a versão no pubspec.yaml do app, sem mexer no git.

O número de build (depois do "+") sempre sobe 1. A partir de 1.0.0+1:
patch leva a 1.0.1+2, minor a 1.1.0+2 e major a 2.0.0+2.
"""

import re
import sys

from project import APP_FOLDER, REPOSITORY_ROOT, fail

PUBSPEC = REPOSITORY_ROOT / APP_FOLDER / "pubspec.yaml"
VERSION_LINE = re.compile(rb"^version: (\d+)\.(\d+)\.(\d+)\+(\d+)", re.MULTILINE)


def main() -> None:
    # Em bytes, para não trocar as quebras de linha do arquivo.
    pubspec = PUBSPEC.read_bytes()
    current = VERSION_LINE.search(pubspec)
    if current is None:
        fail(f'Não achei "version: X.Y.Z+N" em {PUBSPEC}')

    major, minor, patch, build = (int(number) for number in current.groups())
    match sys.argv[1:]:
        case ["major"]:
            next_version = f"{major + 1}.0.0"
        case ["minor"]:
            next_version = f"{major}.{minor + 1}.0"
        case ["patch"]:
            next_version = f"{major}.{minor}.{patch + 1}"
        case _:
            fail(
                "Diga o que aumentar: rps bump patch (correção), minor (novidade) "
                "ou major (mudança grande)."
            )

    next_line = f"version: {next_version}+{build + 1}"
    PUBSPEC.write_bytes(VERSION_LINE.sub(next_line.encode(), pubspec, count=1))
    print(f"{current[0].decode()} -> {next_line}")


if __name__ == "__main__":
    main()
