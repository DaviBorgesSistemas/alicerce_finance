"""Gera o APK do Android assinado, installer/dist/Alicerce-<versão>.apk.

  python scripts/build_android.py key   cria a chave de assinatura (uma vez só na vida do app)
  python scripts/build_android.py       faz o build de release e copia o APK para installer/dist

A chave (.jks) fica na pasta do usuário, fora do git. Quem perde a chave não consegue mais
atualizar o app instalado: o Android recusa um APK assinado por outra chave, e a família
teria de desinstalar (apagando o banco) e restaurar de um backup. Guarde uma cópia da chave
e das senhas fora do computador.
"""

import getpass
import os
import re
import shutil
import subprocess
import sys
from pathlib import Path

from project import APP_FOLDER, REPOSITORY_ROOT, fail, fvm_command

APP_DIRECTORY = REPOSITORY_ROOT / APP_FOLDER
KEY_PROPERTIES_FILE = APP_DIRECTORY / "android/key.properties"
KEYSTORE_FILE = Path.home() / ".alicerce" / "alicerce-release.jks"
KEY_ALIAS = "alicerce"
KEY_VALIDITY_DAYS = 10_000
MINIMUM_PASSWORD_LENGTH = 8
BUILT_APK = APP_DIRECTORY / "build/app/outputs/flutter-apk/app-release.apk"
OUTPUT_DIRECTORY = REPOSITORY_ROOT / "installer/dist"


def read_app_version() -> str:
    pubspec = (APP_DIRECTORY / "pubspec.yaml").read_text("utf-8")
    version = re.search(r"^version:\s*(\d+\.\d+\.\d+)", pubspec, re.MULTILINE)
    if version is None:
        fail('Não achei a linha "version: X.Y.Z" no pubspec.yaml do app.')
    return version[1]


def find_keytool() -> str:
    on_path = shutil.which("keytool")
    if on_path:
        return on_path
    java_home = os.environ.get("JAVA_HOME")
    if java_home and (Path(java_home) / "bin/keytool.exe").exists():
        return str(Path(java_home) / "bin/keytool.exe")
    fail("keytool não encontrado. Instale o JDK 17 ou defina JAVA_HOME.")


def ask_new_password() -> str:
    password = getpass.getpass("Senha da chave (mínimo 8 caracteres): ")
    if len(password) < MINIMUM_PASSWORD_LENGTH:
        fail(f"A senha precisa ter pelo menos {MINIMUM_PASSWORD_LENGTH} caracteres.")
    if getpass.getpass("Repita a senha: ") != password:
        fail("As senhas não conferem.")
    return password


def create_key() -> None:
    if KEYSTORE_FILE.exists() or KEY_PROPERTIES_FILE.exists():
        fail(
            f"Já existe uma chave ({KEYSTORE_FILE}). Criar outra impediria atualizar o app "
            "já instalado. Apague os dois arquivos só se tiver certeza."
        )
    keytool = find_keytool()
    password = ask_new_password()
    KEYSTORE_FILE.parent.mkdir(parents=True, exist_ok=True)
    # A senha vai por variável de ambiente para não aparecer na linha de comando.
    environment = {**os.environ, "ALICERCE_KEY_PASSWORD": password}
    created = subprocess.run(
        [
            keytool, "-genkeypair", "-keystore", str(KEYSTORE_FILE),
            "-alias", KEY_ALIAS, "-keyalg", "RSA", "-keysize", "2048",
            "-validity", str(KEY_VALIDITY_DAYS),
            "-dname", "CN=Alicerce, O=DCB Sys, C=BR",
            "-storepass:env", "ALICERCE_KEY_PASSWORD",
            "-keypass:env", "ALICERCE_KEY_PASSWORD",
        ],
        env=environment,
    )
    if created.returncode != 0:
        fail("O keytool falhou. Veja a mensagem acima.")
    # O Gradle lê barras normais mesmo no Windows.
    KEY_PROPERTIES_FILE.write_text(
        f"storeFile={KEYSTORE_FILE.as_posix()}\n"
        f"storePassword={password}\n"
        f"keyAlias={KEY_ALIAS}\n"
        f"keyPassword={password}\n",
        "utf-8",
    )
    print(f"\nChave criada em {KEYSTORE_FILE}")
    print(f"Senha gravada em {KEY_PROPERTIES_FILE} (fora do git).")
    print("Guarde AGORA uma cópia do .jks e da senha fora deste computador.")


def build_apk() -> None:
    if not KEY_PROPERTIES_FILE.exists():
        fail('Falta a chave de assinatura. Rode primeiro: python scripts/build_android.py key')
    app_version = read_app_version()
    build = subprocess.run(fvm_command("flutter build apk --release"), cwd=APP_DIRECTORY)
    if build.returncode != 0:
        fail("O build do app falhou. Veja a mensagem acima.")
    OUTPUT_DIRECTORY.mkdir(parents=True, exist_ok=True)
    output_file = OUTPUT_DIRECTORY / f"Alicerce-{app_version}.apk"
    shutil.copy2(BUILT_APK, output_file)
    print(f"Pronto: {output_file}")


def main() -> None:
    command = sys.argv[1] if len(sys.argv) > 1 else "apk"
    if command == "key":
        create_key()
    elif command == "apk":
        build_apk()
    else:
        fail('Use "key" ou nada: python scripts/build_android.py [key]')


if __name__ == "__main__":
    main()
