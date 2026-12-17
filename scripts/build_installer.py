"""Gera o instalador do Windows, installer/dist/Alicerce-Setup.exe.

1. Faz o build de release do app com o Flutter do projeto.
2. Copia as DLLs do Visual C++ para a pasta Release (sem elas o app não abre num
   Windows limpo).
3. Compila installer/alicerce.iss com o Inno Setup, passando a versão lida do
   pubspec.yaml do app (a única fonte da versão).
"""

import os
import re
import shutil
import subprocess
from pathlib import Path

from project import APP_FOLDER, REPOSITORY_ROOT, fail, fvm_command

APP_DIRECTORY = REPOSITORY_ROOT / APP_FOLDER
RELEASE_DIRECTORY = APP_DIRECTORY / "build/windows/x64/runner/Release"
INSTALLER_DIRECTORY = REPOSITORY_ROOT / "installer"
VISUAL_CPP_DLLS = ("msvcp140.dll", "vcruntime140.dll", "vcruntime140_1.dll")


def read_app_version() -> str:
    pubspec = (APP_DIRECTORY / "pubspec.yaml").read_text("utf-8")
    # "1.0.0+3": o instalador usa só a parte X.Y.Z; o "+3" é o número de build do Flutter.
    version = re.search(r"^version:\s*(\d+\.\d+\.\d+)", pubspec, re.MULTILINE)
    if version is None:
        fail('Não achei a linha "version: X.Y.Z" no pubspec.yaml do app.')
    return version[1]


def find_inno_setup_compiler() -> Path:
    on_path = shutil.which("iscc")
    if on_path:
        return Path(on_path)
    install_folders = (
        Path(os.environ.get("ProgramFiles(x86)", "")),
        Path(os.environ.get("ProgramFiles", "")),
        Path(os.environ.get("LOCALAPPDATA", "")) / "Programs",
    )
    for folder in install_folders:
        compiler = folder / "Inno Setup 6" / "ISCC.exe"
        if compiler.exists():
            return compiler
    fail('Inno Setup 6 não encontrado. Instale com "winget install JRSoftware.InnoSetup".')


def copy_visual_cpp_dlls() -> None:
    print("==> Copiando as DLLs do Visual C++")
    system_directory = Path(os.environ["SystemRoot"]) / "System32"
    for dll in VISUAL_CPP_DLLS:
        shutil.copy2(system_directory / dll, RELEASE_DIRECTORY)


def main() -> None:
    if os.name != "nt":
        fail("O instalador só pode ser gerado no Windows.")
    app_version = read_app_version()
    # Antes do build, que é demorado, para avisar logo se faltar.
    compiler = find_inno_setup_compiler()

    build = subprocess.run(fvm_command("flutter build windows --release"), cwd=APP_DIRECTORY)
    if build.returncode != 0:
        fail("O build do app falhou. Veja a mensagem acima.")
    copy_visual_cpp_dlls()
    print(f"==> Compilando o instalador {app_version}")
    inno_setup = subprocess.run(
        [compiler, f"/DAppVersion={app_version}", INSTALLER_DIRECTORY / "alicerce.iss"]
    )
    if inno_setup.returncode != 0:
        fail("O Inno Setup falhou. Veja a mensagem acima.")
    print(f"Pronto: {INSTALLER_DIRECTORY / 'dist' / 'Alicerce-Setup.exe'}")


if __name__ == "__main__":
    main()
