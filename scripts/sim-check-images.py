#!/usr/bin/env python3
"""Simulator Check のジョブのログから画像を取り出す（クラウドのセッションは artifact を落とせないため）。

使い方:
  gh api repos/es0612/HiraganaMatchingGame/actions/jobs/<job_id>/logs > log.txt
  python3 -I scripts/sim-check-images.py log.txt <出力先のフォルダ>
"""
import base64
import binascii
import os
import re
import sys

STAMP = re.compile(r"^\S+Z ")


class LogError(ValueError):
    """ログが途中で切れている・base64 が壊れているとき。取りこぼしに気づけるよう黙って捨てない。"""


def extract(text):
    images, name, chunks = [], None, []
    for raw in text.splitlines():
        line = STAMP.sub("", raw.rstrip("\r"), count=1)
        if line.startswith("SIMCHECK-IMG-BEGIN "):
            if name is not None:
                raise LogError(f"{name} の終わりが無いまま次の画像が始まった")
            name, chunks = line.split(" ", 1)[1].strip(), []
        elif line == "SIMCHECK-IMG-END" and name is not None:
            try:
                data = base64.b64decode("".join(chunks), validate=True)
            except binascii.Error as e:
                raise LogError(f"{name} の base64 が壊れている: {e}") from e
            images.append((name, data))
            name = None
        elif name is not None:
            chunks.append(line.strip())
    if name is not None:
        raise LogError(f"{name} の途中でログが切れている（SIMCHECK-IMG-END が無い）")
    return images


def main():
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    log, out = sys.argv[1], sys.argv[2]
    try:
        images = extract(open(log, encoding="utf-8", errors="replace").read())
    except LogError as e:
        sys.exit(f"取り出せない: {e}")
    if not images:
        sys.exit("ログに画像が見つからない（SIMCHECK-IMG-BEGIN が 0 件）")
    os.makedirs(out, exist_ok=True)
    for name, data in images:
        path = os.path.join(out, re.sub(r"[^\w.-]", "_", name) + ".jpg")
        with open(path, "wb") as f:
            f.write(data)
        print(path, len(data))


if __name__ == "__main__":
    main()
