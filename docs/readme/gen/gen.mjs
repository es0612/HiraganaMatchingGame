// ひらがなマッチングゲーム の README の絵: node docs/readme/gen/gen.mjs（リポジトリの一番上で流す）
// npm i --no-save opentype.js @expo-google-fonts/m-plus-rounded-1c
// 色は AppPalette.swift と同じ。もっちーは Assets.xcassets/Mocchi の絵を小さくしたもの（mocchi-*.png）。文や数字は DATA だけを直す
import { fileURLToPath } from 'node:url'
import { Motion, at, build, circ, line, oval, pick, picture, r1, rr, shape, star, storeButton, svg, typeset } from './kit.mjs'
const { W, text } = typeset({ 9: ['m-plus-rounded-1c', 'MPLUSRounded1c', '900Black'], 7: ['m-plus-rounded-1c', 'MPLUSRounded1c', '700Bold'] })

// ---- 中身（出どころ: HiraganaCatalog.swift、docs/design/design-system.md、ストアの画像の文）
const DATA = {
  name: ['ひらがな', 'マッチングゲーム'], sub: 'きいて、えらんで、できたね！',
  cards: [['ねこ', 'cat'], ['ありさん', 'ant'], ['すいか', 'melon']],
  levels: [['あ', 5, 0], ['か', 10, 2], ['さ', 15, 4], ['た', 20, 6], ['な', 25, 8], ['は', 30, 10], ['ま', 35, 12], ['や', 38, 14], ['ら', 43, 16], ['わ', 46, 18]],
}
const C = { sky: '#3fa9f5', light: '#e6f4fe', deep: '#1a6fc0', sun: '#ffd54a', ink: '#1e2a5a', soft: '#5b6488', cheek: '#ff8fa3' }
const T = {
  light: { bg: C.sky, glow: '#63bbf8', ink: C.ink, head: C.ink, card: C.light, line: '#a9d8fb', lock: '#eef2f6', lt: '#8d97b3' },
  dark: { bg: '#24346f', glow: '#2f4488', ink: '#ffffff', head: '#eaf4ff', card: '#ffffff', line: C.sky, lock: '#26335c', lt: '#9aa8d4' },
}
const mocchi = (e, x, y, s) => picture(fileURLToPath(new URL(`mocchi-${e}.png`, import.meta.url)), x - s / 2, y - s / 2, s, s)
// カードの絵。50 の大きさで、真ん中が 0
const ART = {
  cat: shape('M-20 -4L-18 -23L-6 -15h12L18 -23L20 -4q2 21 -20 21t-20 -21z', '#f7b13c', ' stroke="#f7b13c" stroke-width="3" stroke-linejoin="round"') + shape('M-16 -18l6 4l-5 5zM16 -18l-6 4l5 5z', '#fbd9a0') + circ(-8, -3, 2.9, C.ink) + circ(8, -3, 2.9, C.ink) + shape('M-3 3h6l-3 3.4z', '#e0637d') + line('M0 6.5q-3 4 -6 1.4M0 6.5q3 4 6 1.4M-14 4l-10 -2M-14 8l-10 2M14 4l10 -2M14 8l10 2', C.ink, 1.6),
  ant: line('M-6 4l-7 13M-1 5l-1 14M4 4l7 13M-7 2l-12 7M5 2l12 8M17 -9l7 -9M14 -10l1 -11', '#3a2a2a', 2.3) + oval(-16, -3, 11, 8, '#4b3535') + oval(0, 0, 7.5, 6, '#5a4040') + circ(14, -4, 8, '#4b3535') + circ(16.5, -5.5, 2.4, '#ffffff') + circ(17.1, -5.3, 1.2, C.ink),
  melon: shape('M-25 -9A25 25 0 0 0 25 -9z', '#2f9a54') + shape('M-21.5 -9A21.5 21.5 0 0 0 21.5 -9z', '#eaf7d8') + shape('M-18.5 -9A18.5 18.5 0 0 0 18.5 -9z', '#f4566a') + [[-9, -4], [0, -3], [9, -4], [-4.5, 3], [4.5, 3]].map(([a, b]) => oval(a, b, 1.5, 2.4, '#3a2230')).join(''),
}
const kana = (s, x, y, z, r = .23) => rr(x - z / 2, y - z / 2 + z * .045, z, z, z * r, '#0f2a66', ' opacity=".2"') + rr(x - z / 2, y - z / 2, z, z, z * r, C.sun) + text(s, x, y + z * .235, z * .66, C.ink, 9, 'm')

// ---- 冒頭の絵: 「あ」を聞いて、ありさんを選ぶと、もっちーがよろこぶ
function hero(w, th, stop) {
  const t = T[th], m = new Motion(11, stop), side = w >= 600, H = pick(w, 336, 266, 500, 424), P = pick(w, 42, 28, 28, 20)
  const nz = pick(w, 64, 48, 62, 50), n2 = pick(w, 41, 30.5, 42, 33), ny = pick(w, 136, 108, 84, 68), sz = pick(w, 19, 14.5, 19, 15.5)
  const rx = side ? pick(w, 434, 326) : 0, rw = side ? w - rx - pick(w, 30, 20) : w, cx = rx + rw / 2, top = side ? 0 : pick(w, 0, 0, 192, 162)
  let b = `<clipPath id="c"><rect width="${w}" height="${H}" rx="18"/></clipPath><g clip-path="url(#c)">\n` + rr(0, 0, w, H, 0, t.bg) + circ(cx, side ? H * .62 : H * .74, pick(w, 236, 184, 206, 168), t.glow)
  b += text(DATA.name[0], P - 2, ny, nz, t.ink, 9) + text(DATA.name[1], P - 1, ny + n2 * 1.3, n2, t.ink, 9) + text(DATA.sub, P, ny + n2 * 1.3 + sz * 2, sz, t.ink, 7)
  // もっちーと「あ」
  const ms = pick(w, 172, 136, 164, 138), my = top + pick(w, 96, 75, 74, 62), mx = cx - ms * .5, kz = pick(w, 104, 82, 98, 82), kx = cx + ms * .48, ky = my + kz * .06
  const hop = [[0, {}], [6.1, {}], [6.3, { y: -12 }], [6.5, {}], [6.66, { y: -8 }], [6.82, {}], [11, {}]]
  b += m.g(hop, m.show([[0, 2.6], [5.9, 11]], mocchi('happy', mx, my, ms), true) + m.show([[2.6, 5.9]], mocchi('normal', mx, my, ms), false), 0, 0)
  b += m.g([[0, {}], [3, {}], [3.2, { s: 1.1 }], [3.5, {}], [3.8, { s: 1.06 }], [4.1, {}]], kana('あ', kx, ky, kz), kx, ky)
  for (const i of [0, 1, 2]) { const R = kz * (.14 + i * .13), X = kx + kz * .56, q = R * .7; b += m.show([[3.05 + i * .16, 4.4]], line(`M${r1(X + q)} ${r1(ky - q)}A${r1(R)} ${r1(R)} 0 0 1 ${r1(X + q)} ${r1(ky + q)}`, t.ink, pick(w, 6, 5, 6, 5)), false) }
  // えらぶカード
  const g = pick(w, 14, 11, 14, 10), cw = pick(w, 108, 84, 116, 86), ch = cw * 1.06, cy = H - ch / 2 - pick(w, 24, 19, 26, 22), lz = pick(w, 15.5, 12.5, 16.5, 13)
  DATA.cards.forEach(([n, k], i) => { const x = cx + (i - 1) * (cw + g), ok = k === 'ant', y = cy
    const face = rr(x - cw / 2, y - ch / 2 + 4, cw, ch, 16, '#0f2a66', ' opacity=".2"') + rr(x - cw / 2, y - ch / 2, cw, ch, 16, '#ffffff') + at(x, y - ch * .1, ART[k], cw / 74) + text(n, x, y + ch * .38, lz, C.ink, 9, 'm')
    const ring = rr(x - cw / 2 - 1, y - ch / 2 - 1, cw + 2, ch + 2, 17, 'none', ` stroke="${C.sun}" stroke-width="6"`)
    b += ok ? m.g([[0, {}], [4.6, {}], [4.8, { y: -5 }], [5, {}], [5.6, { s: .94 }], [5.8, { s: 1.07 }], [6, {}]], face + m.show([[0, 2.5], [5.62, 11]], ring, true), x, y) : m.g([[0, {}], [4.4 + i * .2, {}], [4.6 + i * .2, { y: -5 }], [4.8 + i * .2, {}]], face) })
  // できたねの星
  const sy = top + pick(w, 26, 21, 14, 12), sr = pick(w, 13, 10.5, 13, 11)
  ;[[-.02, 0], [-.98, .05], [.98, 1.2]].forEach(([a, c], i) => { const X0 = [cx - ms * .02, mx - ms * .6, kx + kz * .74][i], Y = [my - ms * .46, my - ms * .22, my - kz * .36][i], R = sr * [1, 1.25, 1.1][i], X = Math.max(X0, R * 1.35 + 4); b += m.g([[0, {}], [2.4, {}], [2.6, { o: 0 }], [6 + i * .18, { o: 0, s: .2, r: -40 }], [6.25 + i * .18, { s: 1.35, r: 8 }], [6.45 + i * .18, {}]], star(X, Y, R, C.sun), X, Y) })
  return svg(w, H, m, b + '</g>\n')
}

// ---- レベル: 星が集まると、次の行が開く
function levels(w, th, stop) {
  const t = T[th], m = new Motion(13, stop), cols = 5, g = pick(w, 12, 10, 8, 6), cw = (w - g * (cols - 1)) / cols, ch = pick(w, 118, 104, 96, 82), H = ch * 2 + g
  const big = pick(w, 42, 35, 32, 25), z = pick(w, 14, 12.5, 12.5, 11.5); let b = ''
  DATA.levels.forEach(([k, n, s], i) => { const x = (i % cols) * (cw + g), y = Math.floor(i / cols) * (ch + g), X = x + cw / 2, sw = W(String(s), z, 9), sx = X - (z * 1.25 + sw) / 2, by = y + ch - z * .95
    const open = rr(x + 1.5, y + 1.5, cw - 3, ch - 3, 16, t.card, ` stroke="${t.line}" stroke-width="3"`) + text(k, X, y + ch * .4, big, C.ink, 9, 'm') + text(`${n} 文字`, X, y + ch * .6, z, C.soft, 7, 'm')
      + star(sx + z * .5, by - z * .36, z * .5, '#f2b400') + text(String(s), sx + z * 1.25, by, z, C.ink, 9)
    b += m.g([[0, {}], [1.2 + i * .9, {}], [1.42 + i * .9, { y: -7 }], [1.66 + i * .9, {}]], open)
    if (!i) return
    const lock = rr(x, y, cw, ch, 17, t.lock) + text(k, X, y + ch * .4, big, t.lt, 9, 'm') + rr(X - z * .62, y + ch * .6, z * 1.24, z * 1.02, z * .25, t.lt) + line(`M${r1(X - z * .36)} ${r1(y + ch * .6)}v${r1(-z * .3)}a${r1(z * .36)} ${r1(z * .36)} 0 0 1 ${r1(z * .72)} 0v${r1(z * .3)}`, t.lt, r1(z * .2)) 
    b += m.show([[.6, 1.3 + i * .9]], lock, false, .15) })
  return svg(w, H, m, b)
}

// ---- 見出し: 「あ」「か」「さ」のカードが章の順番
export const heads = [['screens', 'あそびかた'], ['levels', '10 レベルで 46 文字']]
export function head(i, th, stop) {
  const t = T[th], m = new Motion(5, stop), z = 21.5, s = heads[i][1], n = i + 1, bw = 20 + n * 24
  let b = ''; for (let k = 0; k < n; k++) { const x = 22 + k * 25; b += m.g([[0, {}], [1.6 + k * .4, {}], [1.8 + k * .4, { r: 9 }], [2 + k * .4, { r: -5 }], [2.2 + k * .4, {}]], `<g transform="rotate(${k % 2 ? 7 : -8} ${x} 24)">` + kana('あかさ'[k], x, 23, 30) + '</g>\n', x, 24) }
  return svg(Math.ceil(bw + 10 + W(s, z, 9) + 2), 46, m, b + text(s, bw + 8, 33, z, t.head, 9))
}
export const store = th => storeButton({ text, W }, 'App Store でもっちーと遊ぶ', C.sun, C.ink, 9)
export const FIGS = { hero: [hero, 11], levels: [levels, 13] }

if (process.argv[1]?.endsWith('gen.mjs')) build({ figs: FIGS, heads, head, store, storeText: 'App Store でひらがなマッチングゲームを見る',
  alt: { hero: `ひらがなマッチングゲーム。${DATA.sub} 「あ」を聞いて「ありさん」のカードを選ぶと、もっちーがよろこぶ`, levels: DATA.levels.map(([k, n, s], i) => `レベル ${i + 1} は${i ? `あ〜${k}行` : 'あ行'}の ${n} 文字（星 ${s}）`).join('、') },
  photos: { screens: 'ストアの画像 5 枚。きいて、えらんで、できたね！ あ行から 1 行ずつ。おぼえた文字がふえていく' } })
