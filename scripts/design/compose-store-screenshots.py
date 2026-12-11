#!/usr/bin/env python3
"""ストア用のスクリーンショットを組み立てる（青い背景 + 白い吹き出しのキャプション + 角丸の画面）。

使い方:
  compose-store-screenshots.py <出力フォルダ> <幅> <高さ> <画面の幅> <文字の大きさ> <画面の上端> <名前>=<画面の PNG>=<キャプション> ...
  キャプションの改行は | で書く。出力は <名前>.jpg（透明部分なし）。途中の <名前>.html と <名前>.png も同じフォルダに残る。

v1.0.5 で使った値（docs/RELEASE_v1.0.5.md）:
  iPhone: 1320 2868 1040 84 560 ／ iPad: 2064 2752 1720 76 400

Google Chrome のヘッドレス表示で HTML を画像にするので、Chrome が要る。
"""
import base64, pathlib, subprocess, sys, tempfile

CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
out_dir = pathlib.Path(sys.argv[1]); W, H, SW, FS, TOP = map(int, sys.argv[2:7])
out_dir.mkdir(parents=True, exist_ok=True)
profile_dir = tempfile.mkdtemp(prefix="compose-store-")  # Chrome の作業用。出力フォルダを汚さない
for spec in sys.argv[7:]:
    name, png, caption = spec.split("=", 2)
    data = base64.b64encode(pathlib.Path(png).read_bytes()).decode()
    lines = "".join(f"<div>{line}</div>" for line in caption.split("|"))
    html = f"""<!DOCTYPE html><html lang="ja"><meta charset="utf-8"><style>
html,body{{margin:0;width:{W}px;height:{H}px;overflow:hidden;background:#3FA9F5}}
.cap{{position:absolute;left:0;right:0;top:0;height:{TOP}px;display:flex;align-items:center;justify-content:center}}
.bubble{{background:#FFFFFF;color:#1E2A5A;border-radius:{int(FS*0.9)}px;padding:{int(FS*0.45)}px {int(FS*0.9)}px;
font:800 {FS}px/1.35 "Hiragino Maru Gothic ProN","Hiragino Sans",sans-serif;text-align:center;letter-spacing:.02em;
box-shadow:0 {int(FS*0.08)}px 0 rgba(30,42,90,.18)}}
.shot{{position:absolute;left:{(W-SW)//2}px;top:{TOP}px;width:{SW}px;border-radius:{int(SW*0.07)}px;
box-shadow:0 {int(SW*0.012)}px {int(SW*0.03)}px rgba(30,42,90,.35);display:block}}
</style><div class="cap"><div class="bubble">{lines}</div></div><img class="shot" src="data:image/png;base64,{data}"></html>"""
    page = out_dir / f"{name}.html"; page.write_text(html, encoding="utf-8")
    png_out = out_dir / f"{name}.png"
    subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--force-device-scale-factor=1",
                    f"--user-data-dir={profile_dir}", f"--window-size={W},{H}",
                    f"--screenshot={png_out}", page.as_uri()], check=True, capture_output=True, timeout=180)
    jpg = out_dir / f"{name}.jpg"
    subprocess.run(["sips", "-s", "format", "jpeg", "-s", "formatOptions", "92", str(png_out), "--out", str(jpg)], check=True, capture_output=True)
    print(jpg)
