#!/usr/bin/env python3
"""画面のコードに直接書いた色を数える（#74 PR6）。

色は app/HiraganaMatchingGame/DesignSystem/ の共通定義（AppPalette など）を使う決まり
（docs/design/design-system.md 4 章）。見つけた行を file:line: text で出し、
1 行以上なら終了コード 1、0 行なら 0。調べる場所がない・Swift のファイルがないときは 2。--count で数だけ出す。

実行: python3 scripts/check-direct-colors.py [--count] [path]
既定の path は app/HiraganaMatchingGame/Views。
"""

import pathlib
import re
import sys

_COLORS = "pink|orange|blue|purple|green|gray|yellow|red|indigo|cyan|mint|teal|brown|black|white"
_PATTERN = re.compile(
    "|".join(
        [
            r"Color\(red:",
            rf"Color\.({_COLORS}|primary|secondary)\b",
            r"Color\(\.system",
            r"colorScheme",
            r"(Linear|Radial|Angular)Gradient",
            # AppPalette.white のように名前に続く「.」は除き、.white / .secondary だけの形を数える。
            # 文字の太さ（weight: .black / .fontWeight(.black)）は色ではないので除く
            rf"(?<![A-Za-z0-9_])(?<!weight: )(?<!fontWeight\()\.({_COLORS}|primary|secondary)\b",
        ]
    )
)
_DEFAULT = pathlib.Path(__file__).resolve().parents[1] / "app" / "HiraganaMatchingGame" / "Views"


def _strip_comment(line: str) -> str:
    """文字列の外にある // から後ろ（行の後ろのコメント）を取り除く"""
    in_string = False
    for index, char in enumerate(line):
        if char == '"' and (index == 0 or line[index - 1] != "\\"):
            in_string = not in_string
        elif not in_string and line.startswith("//", index):
            return line[:index]
    return line


def is_direct_color(line: str) -> bool:
    return _PATTERN.search(_strip_comment(line)) is not None


def find(root: pathlib.Path) -> list[str]:
    found = []
    for path in sorted(root.rglob("*.swift")):
        for number, line in enumerate(path.read_text(encoding="utf-8").splitlines(), start=1):
            if is_direct_color(line):
                found.append(f"{path}:{number}: {line.strip()}")
    return found


def main(argv: list[str]) -> int:
    count_only = "--count" in argv
    paths = [arg for arg in argv if arg != "--count"]
    root = pathlib.Path(paths[0]) if paths else _DEFAULT
    # 調べる場所がない・Swift のファイルがないときは、何も調べずに緑にしない
    if not root.is_dir() or not any(root.rglob("*.swift")):
        print(f"調べる Swift のファイルがありません: {root}", file=sys.stderr)
        return 2
    found = find(root)
    if count_only:
        print(len(found))
    else:
        for item in found:
            print(item)
        if found:
            print(f"直接書いた色が {len(found)} 行あります。DesignSystem の AppPalette などを使ってください（docs/design/design-system.md）。")
    return 1 if found else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
