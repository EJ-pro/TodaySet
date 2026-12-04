// Draws the TodaySet app icon and splash images into assets/branding/.
// Design: "today's page" — a coral calendar page with a dumbbell.
// Run from the repo root: node tools/make_icons.js   (needs Playwright + Chromium)
// Then: dart run flutter_launcher_icons && dart run flutter_native_splash:create
const { chromium } = require('playwright');
const path = require('path');
const fs = require('fs');
const OUT = process.argv[2] || path.join('assets', 'branding');
const FONT = process.argv[3] || path.join('assets', 'fonts', 'SpaceGrotesk-Variable.ttf');
const BG = '#0B0B0F', CORAL_A = '#FF3B6B', CORAL_B = '#FF7A4D', CORAL_DARK = '#B8143C', CORAL_TEXT = '#FF6B81', WHITE = '#F3F4F6';

const dumbbell = (x, y, w, col, rot = 0) => {
  const u = w / 10;
  return `<g transform="rotate(${rot} ${x} ${y})" fill="${col}">
    <rect x="${x - 3.1 * u}" y="${y - 0.42 * u}" width="${6.2 * u}" height="${0.84 * u}" rx="${0.3 * u}"/>
    <rect x="${x - 4.3 * u}" y="${y - 1.75 * u}" width="${1.3 * u}" height="${3.5 * u}" rx="${0.5 * u}"/>
    <rect x="${x + 3 * u}" y="${y - 1.75 * u}" width="${1.3 * u}" height="${3.5 * u}" rx="${0.5 * u}"/>
    <rect x="${x - 5.1 * u}" y="${y - 1.1 * u}" width="${1 * u}" height="${2.2 * u}" rx="${0.4 * u}"/>
    <rect x="${x + 4.1 * u}" y="${y - 1.1 * u}" width="${1 * u}" height="${2.2 * u}" rx="${0.4 * u}"/>
  </g>`;
};

// The mark on a 1024 grid (spans x 202–822, y 176–836).
const HEADER = 'M 202 366 A 120 120 0 0 1 322 246 H 702 A 120 120 0 0 1 822 366 V 406 H 202 Z';
const mark = () => `
  <defs><linearGradient id="page" x1="0" y1="0" x2="1" y2="1">
    <stop offset="0" stop-color="${CORAL_A}"/><stop offset="1" stop-color="${CORAL_B}"/>
  </linearGradient></defs>
  <rect x="202" y="246" width="620" height="590" rx="120" fill="url(#page)"/>
  <path d="${HEADER}" fill="${CORAL_DARK}"/>
  <rect x="336" y="176" width="64" height="150" rx="32" fill="${WHITE}" stroke="${BG}" stroke-width="24"/>
  <rect x="624" y="176" width="64" height="150" rx="32" fill="${WHITE}" stroke="${BG}" stroke-width="24"/>
  ${dumbbell(512, 620, 440, BG, -30)}`;

// Single colour with cut-outs, for Android 13 themed icons.
const markMono = () => `
  <defs><mask id="m">
    <rect x="202" y="246" width="620" height="590" rx="120" fill="white"/>
    <rect x="202" y="402" width="620" height="22" fill="black"/>
    <rect x="336" y="176" width="64" height="150" rx="32" fill="white" stroke="black" stroke-width="24"/>
    <rect x="624" y="176" width="64" height="150" rx="32" fill="white" stroke="black" stroke-width="24"/>
    ${dumbbell(512, 620, 440, 'black', -30)}
  </mask></defs>
  <rect width="1024" height="1024" fill="#FFFFFF" mask="url(#m)"/>`;

// Mark scaled around the centre of the 1024 grid (the mark's centre is ~ (512, 506)).
const scaled = (inner, k) => `<g transform="translate(512 512) scale(${k}) translate(-512 -506)">${inner}</g>`;
const svg = (px, inner, bg) => `<svg xmlns="http://www.w3.org/2000/svg" width="${px}" height="${px}" viewBox="0 0 1024 1024">${bg ? `<rect width="1024" height="1024" fill="${bg}"/>` : ''}${inner}</svg>`;

const files = {
  'icon.png': svg(1024, scaled(mark(), 1.0), BG),                    // iOS + legacy Android (opaque)
  'icon_foreground.png': svg(1024, scaled(mark(), 0.64)),            // adaptive: inside the 66% safe zone
  'icon_monochrome.png': svg(1024, scaled(markMono(), 0.64)),        // themed icon
  'splash.png': svg(768, scaled(mark(), 0.62)),                      // splash < Android 12 and iOS (4x image)
  'splash_android12.png': svg(1152, scaled(mark(), 0.6)),            // Android 12+: inside the 2/3 circle
  'mark.png': svg(512, scaled(mark(), 0.95)),                        // in-app intro screen (tight crop)
};

// "TodaySet" wordmark for the bottom of the native splash (Android 12 branding
// area is 200x80 dp; this is 4x). Same in every language: it's the name.
const font = `data:font/ttf;base64,${fs.readFileSync(FONT).toString('base64')}`;
const wordmark = `<html><head><style>
  @font-face { font-family: G; src: url(${font}); font-weight: 300 700; }
  body { margin: 0; width: 800px; height: 320px; display: flex; align-items: center; justify-content: center; background: transparent; }
  span { font: 700 118px G; font-variation-settings: 'wght' 700; letter-spacing: -4px; }
</style></head><body><span><span style="color:${WHITE}">Today</span><span style="color:${CORAL_TEXT}">Set</span></span></body></html>`;

(async () => {
  const browser = await chromium.launch();
  const page = await browser.newPage();
  await page.setViewportSize({ width: 800, height: 320 });
  await page.setContent(wordmark);
  await page.evaluate(() => document.fonts.ready);
  await page.screenshot({ path: path.join(OUT, 'branding.png'), omitBackground: true });
  console.log('wrote', path.join(OUT, 'branding.png'));
  for (const [name, s] of Object.entries(files)) {
    const px = +s.match(/width="(\d+)"/)[1];
    await page.setViewportSize({ width: px, height: px });
    await page.setContent(`<html><body style="margin:0;background:transparent">${s}</body></html>`);
    await page.screenshot({ path: path.join(OUT, name), omitBackground: true, clip: { x: 0, y: 0, width: px, height: px } });
    console.log('wrote', path.join(OUT, name));
  }
  await browser.close();
})();
