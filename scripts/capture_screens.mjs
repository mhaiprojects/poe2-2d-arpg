#!/usr/bin/env node
/**
 * Capture class select + gameplay states; fails if gameplay matches class select.
 */
import { chromium, devices } from '/tmp/pw-smoke-poe2/node_modules/playwright/index.mjs';
import crypto from 'crypto';
import fs from 'fs';
import path from 'path';

const BASE = process.argv[2] || 'http://127.0.0.1:8877/index.html';
const OUT_DIR = process.env.POE2_SHOTS_DIR || '/tmp/poe2-iter4-shots';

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

async function clickCanvasRel(page, rx, ry) {
  const c = page.locator('#canvas');
  await c.focus();
  const box = await c.boundingBox();
  if (!box) throw new Error('no canvas');
  await c.click({
    position: { x: rx * box.width, y: ry * box.height },
    force: true,
  });
}

async function waitForGame(page) {
  await page.waitForSelector('#canvas', { timeout: 120000 });
  await page.waitForTimeout(5000);
}

async function tryPickAndPlay(page) {
  const pickPoints = [
    [0.11, 0.44],
    [0.11, 0.38],
    [0.35, 0.78],
  ];
  for (const [rx, ry] of pickPoints) {
    await clickCanvasRel(page, rx, ry);
    await page.waitForTimeout(350);
  }
  await clickCanvasRel(page, 0.18, 0.95);
  await page.waitForTimeout(10000);
}

async function capturePanelFlow(page, baseName, vp) {
  if (vp.touch) {
    await clickCanvasRel(page, 0.92, 0.06);
  } else {
    await page.locator('#canvas').focus();
    await page.keyboard.press('Tab');
  }
  await page.waitForTimeout(900);
  const mapShot = sep(baseName, 'map');
  await page.locator('#canvas').screenshot({ path: mapShot });
  const mapMd5 = md5File(mapShot);
  if (vp.touch) await clickCanvasRel(page, 0.92, 0.06);
  else await page.keyboard.press('Tab');
  await page.waitForTimeout(400);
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
  await page.waitForTimeout(400);
  await page.locator('#canvas').screenshot({ path: sep(baseName, 'pause') });
  return mapMd5;
}

async function runViewport(browser, vp, baseUrl) {
  const classUrl = vp.touch ? withQuery(baseUrl, { touch: '1' }) : baseUrl;
  const context = await browser.newContext({
    viewport: { width: vp.width, height: vp.height },
    ...(vp.touch
      ? { hasTouch: true, isMobile: true }
      : {}),
  });
  const page = await context.newPage();
  await page.goto(classUrl, { waitUntil: 'networkidle', timeout: 120000 });
  await waitForGame(page);
  const classShot = sep(vp.name, 'class-select');
  await page.locator('#canvas').screenshot({ path: classShot });
  const classMd5 = md5File(classShot);
  await tryPickAndPlay(page);
  const playUrl = withQuery(baseUrl, {
    autostart: 'warrior',
    ...(vp.touch ? { touch: '1' } : {}),
  });
  await page.goto(playUrl, { waitUntil: 'networkidle', timeout: 120000 });
  await waitForGame(page);
  await page.waitForTimeout(5000);
  const gameShot = sep(vp.name, 'gameplay');
  await page.locator('#canvas').screenshot({ path: gameShot });
  const gameMd5 = md5File(gameShot);
  if (gameMd5 === classMd5) {
    throw new Error(`${vp.name}: gameplay equals class-select`);
  }
  const mapMd5 = await capturePanelFlow(page, vp.name, vp);
  const summary = { viewport: vp.name, classMd5, gameMd5, mapMd5, classShot, gameShot };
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