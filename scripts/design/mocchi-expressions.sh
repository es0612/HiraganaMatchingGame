#!/bin/bash
# もっちーの 4 表情の原画から、共通の枠で切った 900px の PNG を作る（#74）
#
# Gemini の同じチャットで作った表情違いの絵は、体の大きさと位置がそろっている。
# 絵ごとに透明でない範囲で切ると、腕を広げた表情だけ体が小さくなるので、
# 4 枚の範囲を合わせた枠（長いほうの辺 ÷ 0.92 の正方形。横は中央、足元は下から 4%）で全部を切る。
#
# 使い方: scripts/design/mocchi-expressions.sh（リポのルートから）
set -euo pipefail

SOURCE_DIR=docs/design/redesign-2026-12
ASSET_DIR=app/HiraganaMatchingGame/Assets.xcassets/Mocchi
CUTOUT=scripts/design/cutout-foreground.swift
EXPRESSIONS=(normal:MocchiNormal happy:MocchiHappy cheer:MocchiCheer think:MocchiThink)
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT

BOUNDS=""
for pair in "${EXPRESSIONS[@]}"; do
    expression=${pair%%:*}
    line=$(swift "$CUTOUT" "$SOURCE_DIR/mocchi-$expression.jpeg" "$WORK/$expression.png" | grep '^bounds ')
    BOUNDS="$BOUNDS ${line#bounds }"
done

CROP=$(python3 -I -c '
import math, sys
v = list(map(int, sys.argv[1:]))
boxes = [v[i:i + 4] for i in range(0, len(v), 4)]
left = min(b[0] for b in boxes); top = min(b[1] for b in boxes)
right = max(b[0] + b[2] for b in boxes); bottom = max(b[1] + b[3] for b in boxes)
side = math.ceil(max(right - left, bottom - top) / 0.92)
x = round((left + right) / 2 - side / 2)
y = bottom + round(side * 0.04) - side
print(f"{x},{y},{side}")
' $BOUNDS)
echo "crop $CROP"

for pair in "${EXPRESSIONS[@]}"; do
    expression=${pair%%:*}
    name=${pair##*:}
    swift "$CUTOUT" "$SOURCE_DIR/mocchi-$expression.jpeg" "$ASSET_DIR/$name.imageset/$name.png" --crop "$CROP" --size 900 | grep -v '^bounds '
done
