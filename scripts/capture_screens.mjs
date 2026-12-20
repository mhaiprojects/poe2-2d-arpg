#!/usr/bin/env node
/**
 * Capture class select + gameplay via real canvas clicks; content-verified (no autostart).
 */
import { chromium, devices } from '/tmp/pw-smoke-poe2/node_modules/playwright/index.mjs';
import crypto from 'crypto';
import fs from 'fs';
import path from 'path';

const BASE = process.argv[2] || 'http://127.0.0.1:8877/index.html';
const OUT_DIR = process.env.POE2_SHOTS_DIR || '/tmp/poe2-iter5-shots';
const CLASS_PICK = process.env.POE2_PICK_CLASS || 'druid';

const VIEWPORTS = [
  { name: 'desktop-1280x720', width: 1280, height: 720 },
  { name: 'mobile-land-844x390', width: 844, height: 390, touch: true },
  { name: 'mobile-port-390x844', width: 390, height: 844, touch: true },
  { name: 'tablet-land-1024x768', width: 1024, height: 768, touch: true },
];

function md5File(p) {
  return crypto.createHash('md5').update(fs.readFileSync(p)).digest('hex');
}

function sep(baseName, tag) {
  return path.join(OUT_DIR, `${baseName}-${tag}.png`);
}

function withQuery(url, params) {
  const u = new URL(url);
  for (const [k, v] of Object.entries(params)) u.searchParams.set(k, v);
  return u.toString();
}

async function realCanvasClick(page, rx, ry) {
  const box = await page.locator('#canvas').boundingBox();
  if (!box) throw new Error('no canvas');
  const x = box.x + rx * box.width;
  const y = box.y + ry * box.height;
  await page.mouse.move(x, y);
  await page.mouse.down();
  await page.waitForTimeout(80);
  await page.mouse.up();
}

async function realCanvasClickAbs(page, x, y) {
  await page.mouse.move(x, y);
  await page.mouse.down();
  await page.waitForTimeout(80);
  await page.mouse.up();
}

async function waitForGame(page) {
  await page.waitForSelector('#canvas', { timeout: 120000 });
  await page.waitForTimeout(4500);
}

async function readProbe(page) {
  return page.evaluate(() => window.__POE2_SCREEN || null);
}

async function waitPhase(page, phase, timeoutMs = 60000) {
  const t0 = Date.now();
  while (Date.now() - t0 < timeoutMs) {
    const p = await readProbe(page);
    if (p && p.phase === phase) return p;
    await page.waitForTimeout(250);
  }
  throw new Error(`timeout waiting phase=${phase}`);
}

async function sampleCanvasRGBA(page, rx, ry) {
  return page.evaluate(({ rx, ry }) => {
    const c = document.getElementById('canvas');
    if (!c) return null;
    const ctx = c.getContext('2d');
    if (!ctx) return null;
    const x = Math.floor(rx * c.width);
    const y = Math.floor(ry * c.height);
    const d = ctx.getImageData(x, y, 1, 1).data;
    return { r: d[0], g: d[1], b: d[2], a: d[3] };
  }, { rx, ry });
}

async function assertNotClassSelect(page) {
  const probe = await readProbe(page);
  if (probe && probe.phase === 'class_select') {
    throw new Error('still on class_select');
  }
  const hud = await sampleCanvasRGBA(page, 0.06, 0.92);
  if (hud && hud.g > 180 && hud.r < 80) {
    throw new Error('HUD sample looks like class-select green bar');
  }
}

async function assertGameplay(page) {
  await waitPhase(page, 'gameplay', 90000);
  const probe = await readProbe(page);
  if (probe.max_life > 0 && probe.life <= 0) {
    throw new Error('player life is 0 at start');
  }
  if (probe.max_life > 0 && probe.life < probe.max_life * 0.45) {
    throw new Error(`suspicious low life ${probe.life}/${probe.max_life}`);
  }
  await assertNotClassSelect(page);
  const floor = await sampleCanvasRGBA(page, 0.5, 0.55);
  if (!floor || floor.a < 8) {
    throw new Error('floor pixel not visible');
  }
}

async function pickDruidAndPlay(page, vp) {
  const pickCoords = vp.touch
    ? [
        [0.5, 0.42],
        [0.5, 0.55],
        [0.18, 0.72],
        [0.35, 0.88],
      ]
    : [
        [0.12, 0.42],
        [0.12, 0.55],
        [0.12, 0.68],
        [0.12, 0.5],
      ];
  for (let attempt = 0; attempt < 8; attempt++) {
    for (const [rx, ry] of pickCoords) {
      await realCanvasClick(page, rx, ry);
      await page.waitForTimeout(400);
    }
    await realCanvasClick(page, 0.35, 0.94);
    await page.waitForTimeout(800);
    await realCanvasClick(page, 0.22, 0.96);
    await page.waitForTimeout(6000);
    const probe = await readProbe(page);
    if (probe && probe.phase === 'gameplay') return;
    await realCanvasClick(page, 0.72, 0.93);
    await page.waitForTimeout(6000);
    const probe2 = await readProbe(page);
    if (probe2 && probe2.phase === 'gameplay') return;
  }
  throw new Error(`${vp.name}: failed Pick -> Play after retries`);
}

async function openMap(page, vp) {
  if (vp.touch) {
    const probe = await readProbe(page);
    const btn = probe && probe.map_btn;
    const box = await page.locator('#canvas').boundingBox();
    if (btn && box && btn.w > 4 && btn.h > 4) {
      await realCanvasClickAbs(page, box.x + btn.x + btn.w / 2, box.y + btn.y + btn.h / 2);
    } else {
      await realCanvasClick(page, 0.88, 0.05);
    }
  } else {
    await page.locator('#canvas').focus();
    await page.keyboard.press('Tab');
  }
  await page.waitForTimeout(900);
  await waitPhase(page, 'map', 15000);
  const sample = await sampleCanvasRGBA(page, 0.5, 0.5);
  if (!sample || sample.r + sample.g + sample.b < 30) {
    throw new Error('map overlay not visible');
  }
}

async function closeMap(page, vp) {
  if (vp.touch) {
    const probe = await readProbe(page);
    const btn = probe && probe.map_btn;
    const box = await page.locator('#canvas').boundingBox();
    if (btn && box) {
      await realCanvasClickAbs(page, box.x + btn.x + btn.w / 2, box.y + btn.y + btn.h / 2);
    } else {
      await realCanvasClick(page, 0.88, 0.05);
    }
  } else {
    await page.keyboard.press('Tab');
  }
  await page.waitForTimeout(600);
}

async function capturePanelFlow(page, baseName, vp) {
  await openMap(page, vp);
  await page.locator('#canvas').screenshot({ path: sep(baseName, 'map') });
  await closeMap(page, vp);
  await page.keyboard.press('i');
  await page.waitForTimeout(700);
  await page.locator('#canvas').screenshot({ path: sep(baseName, 'inventory') });
  await page.keyboard.press('Escape');
  await page.keyboard.press('p');
  await page.waitForTimeout(700);
  await page.locator('#canvas').screenshot({ path: sep(baseName, 'passives') });
  await page.keyboard.press('Escape');
  await page.keyboard.press('g');
  await page.waitForTimeout(700);
  await page.locator('#canvas').screenshot({ path: sep(baseName, 'gems') });
  await page.keyboard.press('Escape');
  await page.keyboard.press('Escape');
}

async function runViewport(browser, vp, baseUrl) {
  const classUrl = vp.touch ? withQuery(baseUrl, { touch: '1' }) : baseUrl;
  const context = await browser.newContext({
    viewport: { width: vp.width, height: vp.height },
    ...(vp.touch ? { hasTouch: true, isMobile: true } : {}),
  });
  const page = await context.newPage();
  await page.goto(classUrl, { waitUntil: 'networkidle', timeout: 120000 });
  await waitForGame(page);
  const classShot = sep(vp.name, 'class-select');
  await page.locator('#canvas').screenshot({ path: classShot });
  const classMd5 = md5File(classShot);
  await pickDruidAndPlay(page, vp);
  await assertGameplay(page);
  const gameShot = sep(vp.name, 'gameplay');
  await page.locator('#canvas').screenshot({ path: gameShot });
  const gameMd5 = md5File(gameShot);
  if (gameMd5 === classMd5) {
    throw new Error(`${vp.name}: gameplay md5 equals class-select`);
  }
  await capturePanelFlow(page, vp.name, vp);
  const summary = { viewport: vp.name, classMd5, gameMd5, classShot, gameShot, probe: await readProbe(page) };
  console.log(JSON.stringify(summary));
  await context.close();
  return summary;
}

async function main() {
  fs.mkdirSync(OUT_DIR, { recursive: true });
  const browser = await chromium.launch();
  const all = [];
  for (const vp of VIEWPORTS) {
    all.push(await runViewport(browser, vp, BASE));
  }
  await browser.close();
  fs.writeFileSync(path.join(OUT_DIR, 'summary.json'), JSON.stringify(all, null, 2));
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});