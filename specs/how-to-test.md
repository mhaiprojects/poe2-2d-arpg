# How to test PoE2 2D ARPG

_Wrap-up snapshot for Michael, 22 Dec 2026 (AEDT). Local only; nothing pushed._

## 1. One command to test locally (on buspc)

From the repo root `/home/systemadmin/_WS/DevWS2/poe2-2d-arpg`:

```bash
./scripts/test-local.sh
```

What it does:

1. Runs the headless Godot test suite (`./tests/run-tests.sh`) and prints each suite's pass/fail line plus the `TOTAL`. If any test fails it stops and exits non-zero.
2. Serves the committed web build in `docs/` (the same build GitHub Pages serves) and prints:

   ```
   http://127.0.0.1:8877/index.html
   ```

3. Press **Ctrl+C** to stop. The preview server is shut down with the script, so nothing is left running.

Options:

| Command | Effect |
|---------|--------|
| `./scripts/test-local.sh --no-tests` | Skip tests, just start the browser preview |
| `./scripts/test-local.sh --tests-only` | Run tests and exit, no server |
| `./scripts/test-local.sh --desktop` | Run tests, then open the native Godot window (`scripts/play.sh`) |
| `PORT=8878 ./scripts/test-local.sh` | Use another port if 8877 is busy |

If you open the page from another machine on the LAN, bind all interfaces: `HOST=0.0.0.0 ./scripts/test-local.sh`, then use `http://192.168.1.236:8877/index.html`.

Tests only, without the wrapper: `./tests/run-tests.sh`. Native desktop play only: `./scripts/play.sh`.

## 2. Live rendering page

**https://mhaiprojects.github.io/poe2-2d-arpg/**

- Checked 22 Dec 2026 15:15 AEDT: HTTP 200.
- `./tests/verify-live-pck.sh` exit 0: live `index.pck` sha256 `e0d8e29e3d32cd24929cfcab42b0747bc318ca72901d58cdee406d5ca12ff0b7` equals local `docs/index.pck`.
- Build reflected: **Production loop Session 14 / Iteration 21** graphics (game code `04f3b6f`, web export `cf199e6`, 21 Dec 2026 12:13 AEDT).
- Commits after the export (`52cd8cb`, `069bc17`, `10c6f89`) only changed `specs/requests-log.md` and `plans/2026-12-21-poe2-complete-game-production-plan.md` (v8), so the live build matches the latest game code.

## 3. Final test pass — 22 Dec 2026 15:15 AEDT

| Check | Command | Exit | Result |
|-------|---------|------|--------|
| Headless suites + class-select viewport | `./tests/run-tests.sh` | 0 | 37 suites, **TOTAL passed=513 failed=0**; viewport **passed=1 failed=0** |
| Live page | `curl -sS -o /dev/null -w "%{http_code}" https://mhaiprojects.github.io/poe2-2d-arpg/` | 0 | HTTP 200 |
| Live build matches local export | `./tests/verify-live-pck.sh` | 0 | OK, sha256 e0d8e29e… |
| Wrapper | `./scripts/test-local.sh --tests-only` | 0 | Tests OK |
| Wrapper preview + Ctrl+C | `./scripts/test-local.sh` then Ctrl+C | 0 | Local `index.html`, `index.pck`, `index.wasm` HTTP 200; server stopped, port 8877 free |

Notes on the test output: Godot prints one `ERROR: Parameter "data.tree" is null.` from `zone_arena.gd:92 attach_follow_camera` during `test_classes_ascendancies.gd`, plus leak warnings at exit (2 CanvasItem RIDs, 100 ObjectDB instances, 22 resources). These are pre-existing headless noise; all assertions pass and the exit code is 0.

There is no separate lint or typecheck step in this project (no `package.json` or `Makefile`); `./tests/run-tests.sh` is the full automated suite.

## 4. Known caveats — why it is not production-ready

Development was stopped by Michael on 21 Dec 2026 at 14:20 AEDT, at Session 14 / Iteration 21. Plan v8 (`plans/2026-12-21-poe2-complete-game-production-plan.md`) marks acceptance §5 as not met. Open items at stop:

- Player and enemy humanoids are still blocky/voxel-like, not illustration-grade (GFX-PLR-01, GFX-ENY-01, partial).
- Class-select portraits still look block-pixel (GFX-CLS-01, partial).
- Floor seams / lattice remain at cliff edges (MAP-02, partial).
- Area map is grid/basemap with subcell fog, not a PoE2-style hand-drawn map (UI-MAP-01 / UI-MAP-03, open/partial).
- Not done: full cast/hit/death animations verified on web for all 12 classes, boss silhouettes at zoom, per-item loot icons, biome prop library, illustrated campaign graph, full PoE-style UI (orbs, 9-slice, bitmap font), full VFX library, loot filter polish, zone transitions.
- Mobile portrait gameplay fill and font scale were not acceptance-passed on the live matrix; the portrait live screenshot matrix was not shot at Session 14.
- Automated screenshot capture (`scripts/capture_screens.mjs`) hits a wasm probe timeout in the headless environment.
- No Michael production sign-off.

## 5. Untracked files handled in this wrap-up

- `build/tools/__pycache__/generate_pixel_art.cpython-314.pyc`: Python bytecode cache, not committed; `**/__pycache__/` and `*.pyc` added to `.gitignore`.
- `scripts/web_debug_capture.mjs`: a 20 Dec 2026 one-off debug probe that imports Playwright from `/tmp/pw-smoke-poe2/node_modules/playwright` (that folder no longer exists, so it cannot run) and duplicates the tracked `scripts/capture_screens.mjs`. Left on disk, not committed, and added to `.gitignore`.
