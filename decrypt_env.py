import argparse
import os
import pathlib
import sys

from cryptography.fernet import Fernet, InvalidToken


def decrypt_file(enc_path: str, out_path: str, key_env: str) -> None:
    key = os.environ.get(key_env)
    if not key:
        raise RuntimeError(f"Missing decrypt key in environment variable: {key_env}")

    enc_file = pathlib.Path(enc_path)
    if not enc_file.exists():
        raise FileNotFoundError(f"Encrypted file not found: {enc_path}")

    try:
        plaintext = Fernet(key.encode()).decrypt(enc_file.read_bytes())
    except InvalidToken as exc:
        raise RuntimeError("Decryption failed: invalid key or corrupted encrypted file.") from exc

    pathlib.Path(out_path).write_bytes(plaintext)


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(description="Decrypt an encrypted .env file created with Fernet.")
    parser.add_argument("--enc", default=".env.enc", help="Path to encrypted input file (default: .env.enc)")
    parser.add_argument("--out", default=".env", help="Path to decrypted output file (default: .env)")
    parser.add_argument("--key-env", default="ENVCRYPT_KEY", help="Environment variable containing the Fernet key")
    return parser


def main() -> int:
    args = build_parser().parse_args()
    try:
        decrypt_file(args.enc, args.out, args.key_env)
        print(f"Decrypted {args.enc} -> {args.out}")
        return 0
    except Exception as exc:
        print(f"Error: {exc}")
        return 1


if __name__ == "__main__":
    sys.exit(main())
