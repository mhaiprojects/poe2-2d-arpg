#!/usr/bin/env node
/**
 * Capture class select + gameplay via real canvas clicks; map via Tab or touch Map button.
 */
import { chromium, devices } from '/tmp/pw-smoke-poe2/node_modules/playwright/index.mjs';
import crypto from 'crypto';
import fs from 'fs';
import path from 'path';

const BASE = process.argv[2] || 'http://127.0.0.1:8877/index.html';
const OUT_DIR = process.env.POE2_SHOTS_DIR || '/tmp/poe2-iter8-shots';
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

async function focusCanvas(page) {
  const box = await page.locator('#canvas').boundingBox();
  if (!box) return;
  await page.mouse.click(box.x + box.width * 0.5, box.y + box.height * 0.5);
  await page.waitForTimeout(120);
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

async function realCanvasTap(page, rx, ry) {
  const box = await page.locator('#canvas').boundingBox();
  if (!box) throw new Error('no canvas');
  const x = box.x + rx * box.width;
  const y = box.y + ry * box.height;
  await page.touchscreen.tap(x, y);
}

async function waitForGame(page) {
  page.setDefaultTimeout(240000);
  await page.waitForSelector('#canvas', { state: 'attached', timeout: 240000 });
  await page.waitForFunction(
    () => {
      const probe = window.__POE2_SCREEN;
      if (probe && probe.phase) return true;
      const c = document.getElementById('canvas');
      return c && c.width > 0 && c.height > 0;
    },
    null,
    { timeout: 240000 },
  );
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
    if (!ctx) return { webgl: true };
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
  if (hud && !hud.webgl && hud.g > 180 && hud.r < 80) {
    throw new Error('HUD sample looks like class-select green bar');
  }
}

async function assertGameplay(page) {
  await waitPhase(page, 'gameplay', 90000);
  const probe = await readProbe(page);
  if (probe.max_life > 0 && probe.life <= 0) {
    throw new Error(`player life is ${probe.life}/${probe.max_life} in gameplay`);
  }
  await assertNotClassSelect(page);
}

async function walkExploration(page, vp) {
  const moves = vp.touch
    ? [[0.14, 0.78], [0.14, 0.78], [0.5, 0.5]]
    : ['w', 'w', 'd', 'd', 's', 's', 'a', 'a'];
  if (vp.touch) {
    for (const [rx, ry] of moves) {
      const box = await page.locator('#canvas').boundingBox();
      await page.touchscreen.tap(box.x + rx * box.width, box.y + ry * box.height);
      await page.waitForTimeout(400);
    }
  } else {
    for (const key of moves) {
      await page.keyboard.down(key);
      await page.waitForTimeout(280);
      await page.keyboard.up(key);
    }
  }
  await page.waitForTimeout(800);
}

async function pickDruidAndPlay(page, vp) {
  const fallbackPick = vp.touch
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
  for (let attempt = 0; attempt < 10; attempt++) {
    const layout = await readProbe(page);
    const druid = layout && layout.class_ui && layout.class_ui.druid_pick;
    const pick = druid && druid.pick;
    if (pick && pick.cx != null) {
      if (vp.touch) await realCanvasTap(page, pick.cx, pick.cy);
      else await realCanvasClick(page, pick.cx, pick.cy);
    } else {
      for (const [rx, ry] of fallbackPick) {
        if (vp.touch) await realCanvasTap(page, rx, ry);
        else await realCanvasClick(page, rx, ry);
        await page.waitForTimeout(350);
      }
    }
    await page.waitForTimeout(500);
    const layoutAfter = await readProbe(page);
    const play = layoutAfter && layoutAfter.class_ui && layoutAfter.class_ui.play;
    if (play && play.cx != null) {
      if (vp.touch) await realCanvasTap(page, play.cx, play.cy);
      else await realCanvasClick(page, play.cx, play.cy);
    } else {
      if (vp.touch) {
        await realCanvasTap(page, 0.22, 0.96);
        await realCanvasTap(page, 0.72, 0.93);
      } else {
        await realCanvasClick(page, 0.22, 0.96);
        await realCanvasClick(page, 0.72, 0.93);
      }
    }
    await page.waitForTimeout(7000);
    const probe = await readProbe(page);
    if (probe && probe.phase === 'gameplay') return;
  }
  throw new Error(`${vp.name}: failed Pick -> Play after retries`);
}

async function tapMapButton(page, vp) {
  const probe = await readProbe(page);
  const btn = probe && probe.map_btn;
  let cx = btn && btn.cx != null ? btn.cx : 0.92;
  let cy = btn && btn.cy != null ? btn.cy : 0.06;
  if (cx > 1.05 || cx < 0) cx = 0.92;
  if (cy > 1.05 || cy < 0) cy = 0.06;
  await realCanvasTap(page, cx, cy);
  await page.waitForTimeout(1200);
}

async function openMap(page, vp) {
  const before = await readProbe(page);
  if (before && before.map_open) await closeMap(page, vp);
  if (vp.touch) {
    await tapMapButton(page, vp);
  } else {
    await focusCanvas(page);
    await page.keyboard.press('Tab');
    await page.waitForTimeout(1200);
  }
  const opened = await readProbe(page);
  if (!opened || (opened.phase !== 'map' && !opened.map_open)) {
    if (!vp.touch) {
      await focusCanvas(page);
      await page.keyboard.press('Tab');
      await page.waitForTimeout(1200);
    }
    await waitPhase(page, 'map', 20000);
  }
  const sample = await sampleCanvasRGBA(page, 0.5, 0.5);
  if (sample && !sample.webgl && sample.r + sample.g + sample.b < 30) {
    throw new Error('map overlay not visible');
  }
}

async function waitMapClosed(page, timeoutMs = 15000) {
  const t0 = Date.now();
  while (Date.now() - t0 < timeoutMs) {
    const p = await readProbe(page);
    if (p && !p.map_open && p.phase !== 'map') return p;
    await page.waitForTimeout(250);
  }
  throw new Error('timeout waiting map close');
}

async function closeMap(page, vp) {
  for (let attempt = 0; attempt < 3; attempt++) {
    const p = await readProbe(page);
    if (p && !p.map_open && p.phase !== 'map') return p;
    if (vp.touch) {
      const close = p && p.map_close;
      if (close && close.cx != null) await realCanvasTap(page, close.cx, close.cy);
      else await tapMapButton(page, vp);
    } else {
      await focusCanvas(page);
      await page.keyboard.press('Tab');
    }
    await page.waitForTimeout(1000);
  }
  await waitMapClosed(page);
}

async function dragPanGameplay(page, vp) {
  if (!vp.touch) return;
  const box = await page.locator('#canvas').boundingBox();
  if (!box) return;
  const x0 = box.x + box.width * 0.62;
  const y0 = box.y + box.height * 0.45;
  const x1 = box.x + box.width * 0.38;
  const y1 = box.y + box.height * 0.45;
  await page.touchscreen.tap(x0, y0);
  await page.touchscreen.tap(x0, y0);
  await page.waitForTimeout(120);
  await page.mouse.move(x0, y0);
  await page.mouse.down();
  await page.mouse.move(x1, y1, { steps: 8 });
  await page.mouse.up();
  await page.waitForTimeout(600);
}

async function capturePanelFlow(page, baseName, vp) {
  try {
    await openMap(page, vp);
    await page.locator('#canvas').screenshot({ path: sep(baseName, 'map') });
    await closeMap(page, vp);
    if (vp.name.includes('port')) {
      await page.locator('#canvas').screenshot({ path: sep(baseName, 'map-after-close') });
    }
    if (!vp.touch) {
      await focusCanvas(page);
      await page.keyboard.press('i');
      await page.waitForTimeout(1100);
      await page.locator('#canvas').screenshot({ path: sep(baseName, 'inventory') });
      await page.keyboard.press('Escape');
      await page.waitForTimeout(400);
      await focusCanvas(page);
      await page.keyboard.press('p');
      await page.waitForTimeout(1100);
      await page.locator('#canvas').screenshot({ path: sep(baseName, 'passives') });
      await page.keyboard.press('Escape');
      await page.waitForTimeout(400);
      await focusCanvas(page);
      await page.keyboard.press('g');
      await page.waitForTimeout(1100);
      await page.locator('#canvas').screenshot({ path: sep(baseName, 'gems') });
      await page.keyboard.press('Escape');
      await page.waitForTimeout(300);
    }
  } catch (e) {
    console.error('panel flow partial:', e.message);
  }
}

async function runViewport(browser, vp, baseUrl) {
  const classUrl = vp.touch ? withQuery(baseUrl, { touch: '1' }) : baseUrl;
  const context = await browser.newContext({
    viewport: { width: vp.width, height: vp.height },
    ...(vp.touch ? { hasTouch: true, isMobile: true } : {}),
  });
  const page = await context.newPage();
  await page.goto(classUrl, { waitUntil: 'domcontentloaded', timeout: 120000 });
  await waitForGame(page);
  const classShot = sep(vp.name, 'class-select');
  await page.locator('#canvas').screenshot({ path: classShot });
  const classMd5 = md5File(classShot);
  await pickDruidAndPlay(page, vp);
  await assertGameplay(page);
  await walkExploration(page, vp);
  const gameShot = sep(vp.name, 'gameplay');
  await page.locator('#canvas').screenshot({ path: gameShot });
  if (!vp.touch) {
    for (const key of ['d', 'd', 'w']) {
      await page.keyboard.down(key);
      await page.waitForTimeout(320);
      await page.keyboard.up(key);
    }
  } else {
    await dragPanGameplay(page, vp);
  }
  await page.waitForTimeout(500);
  await page.locator('#canvas').screenshot({ path: sep(vp.name, 'gameplay-scrolled') });
  const gameMd5 = md5File(gameShot);
  if (gameMd5 === classMd5) {
    throw new Error(`${vp.name}: gameplay md5 equals class-select`);
  }
  await capturePanelFlow(page, vp.name, vp);
  const probe = await readProbe(page);
  const summary = {
    viewport: vp.name,
    classMd5,
    gameMd5,
    classShot,
    gameShot,
    life: probe && `${probe.life}/${probe.max_life}`,
    probe,
  };
  console.log(JSON.stringify(summary));
  await context.close();
  return summary;
}

async function main() {
  fs.mkdirSync(OUT_DIR, { recursive: true });
  const browser = await chromium.launch({
    args: [
      '--use-gl=angle',
      '--use-angle=swiftshader-webgl',
      '--enable-webgl',
      '--ignore-gpu-blocklist',
      '--disable-dev-shm-usage',
      '--no-sandbox',
    ],
  });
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