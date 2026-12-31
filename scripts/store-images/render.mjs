// ストアの画像を作る: node scripts/store-images/render.mjs [出力先]
// 1) npm i --no-save playwright @fontsource/m-plus-rounded-1c
// 2) docs/submission/screenshots/v1.0.8/raw の画面と、もっちーの絵から、iPhone（1320×2868）と iPad（2064×2752）を 5 枚ずつ出す（透明なし）
// Chrome の表示を画像にするだけなので、Mac が無くても動く。文の書体は M PLUS Rounded 1c（OFL）
import { createRequire } from 'node:module'
import { cpSync, mkdtempSync, mkdirSync, readFileSync, rmSync, writeFileSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { dirname, join, resolve } from 'node:path'
import { fileURLToPath, pathToFileURL } from 'node:url'
const require = createRequire(import.meta.url)
const { chromium } = require('playwright')
const here = dirname(fileURLToPath(import.meta.url)), root = resolve(here, '../..')
const base = join(root, 'docs/submission/screenshots/v1.0.8')
const out = resolve(process.argv[2] ?? base)
const fonts = dirname(require.resolve('@fontsource/m-plus-rounded-1c/package.json', { paths: [process.env.FONT_DIR ?? root] }))
const work = mkdtempSync(join(tmpdir(), 'hiragana-store-'))
cpSync(join(base, 'raw/iphone'), join(work, 'shots'), { recursive: true })
cpSync(join(base, 'raw/ipad'), join(work, 'shotspad'), { recursive: true })
mkdirSync(join(work, 'art'))
for (const m of ['Normal', 'Happy', 'HoldingCard']) {
  cpSync(join(root, `app/HiraganaMatchingGame/Assets.xcassets/Mocchi/Mocchi${m}.imageset/Mocchi${m}.png`), join(work, 'art', `${m}.png`))
}
writeFileSync(join(work, 'fonts.css'), ['800', '900'].map(w =>
  readFileSync(join(fonts, `${w}.css`), 'utf8').replaceAll('./files/', pathToFileURL(join(fonts, 'files')).href + '/')).join('\n'))
const names = ['1-listen', '2-choose', '3-praise', '4-levels', '5-collection']
const browser = await chromium.launch()
try {
  for (const [kind, width, height, scale] of [['iphone', 440, 956, 3], ['ipad', 1032, 1376, 2]]) {
    cpSync(join(here, `${kind}.html`), join(work, `${kind}.html`))
    mkdirSync(join(out, kind), { recursive: true })
    const page = await browser.newPage({ viewport: { width: width * 5, height }, deviceScaleFactor: scale })
    await page.goto(pathToFileURL(join(work, `${kind}.html`)).href, { waitUntil: 'networkidle' })
    await page.evaluate(() => document.fonts.ready)
    for (const [i, name] of names.entries()) {
      await page.screenshot({ path: join(out, kind, `${name}.jpg`), type: 'jpeg', quality: 95, clip: { x: i * width, y: 0, width, height } })
    }
    await page.close()
  }
} finally {
  await browser.close()
  rmSync(work, { recursive: true })
}
console.log(out)
