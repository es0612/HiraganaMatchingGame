#!/usr/bin/env python3
"""Simulator Check のジョブのログから画像を取り出す（クラウドのセッションは artifact を落とせないため）。

使い方:
  gh api repos/es0612/HiraganaMatchingGame/actions/jobs/<job_id>/logs > log.txt
  python3 -I scripts/sim-check-images.py log.txt <出力先のフォルダ>
"""
import base64
import os
import re
import sys

STAMP = re.compile(r"^\S+Z ")


def extract(text):
    images, name, chunks = [], None, []
    for raw in text.splitlines():
        line = STAMP.sub("", raw, count=1)
        if line.startswith("SIMCHECK-IMG-BEGIN "):
            name, chunks = line.split(" ", 1)[1].strip(), []
        elif line == "SIMCHECK-IMG-END" and name is not None:
            images.append((name, base64.b64decode("".join(chunks))))
            name = None
        elif name is not None:
            chunks.append(line.strip())
    return images


def main():
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    log, out = sys.argv[1], sys.argv[2]
    images = extract(open(log, encoding="utf-8", errors="replace").read())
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
