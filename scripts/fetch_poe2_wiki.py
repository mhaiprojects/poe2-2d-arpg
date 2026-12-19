#!/usr/bin/env python3
"""Fetch Path of Exile 2 Wiki pages for offline reference (polite rate limit)."""

from __future__ import annotations

import json
import re
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path
from typing import Any

API_URL = "https://www.poe2wiki.net/w/api.php"
WIKI_BASE = "https://www.poe2wiki.net/wiki/"
USER_AGENT = "ModirPoE2ResearchBot/1.0 (https://github.com/mhaiprojects)"
REQUEST_DELAY_S = 0.25
BATCH_SIZE = 20
OUT_DIR = Path(__file__).resolve().parent.parent / "references" / "poe2-wiki"

CATEGORIES: dict[str, list[str]] = {
    "damage_combat": [
        "Damage",
        "Damage_conversion",
        "Critical_hit",
        "Resistance",
        "Penetration",
        "Armour",
        "Evasion",
        "Energy_shield",
        "Block",
        "Dodge_roll",
        "Stun",
        "Ailment",
        "Ignite",
        "Chill",
        "Freeze",
        "Shock",
        "Electrocute",
        "Bleeding",
        "Poison",
        "Accuracy",
    ],
    "gems_spirit": [
        "Skill_gem",
        "Support_gem",
        "Spirit_gem",
        "Spirit",
        "Uncut_Skill_Gem",
        "Jeweller's_Orb",
    ],
    "equipment_affixes": [
        "Item",
        "Rarity",
        "Modifier",
        "Item_level",
        "Quality",
        "Rune",
        "Soul_Core",
        "Flask",
        "Charm",
        "Unique_item",
    ],
    "crafting": [
        "Crafting",
        "Currency",
        "Orb_of_Transmutation",
        "Orb_of_Augmentation",
        "Regal_Orb",
        "Exalted_Orb",
        "Chaos_Orb",
        "Orb_of_Alchemy",
        "Vaal_Orb",
        "Artificer's_Orb",
        "Armourer's_Scrap",
        "Blacksmith's_Whetstone",
        "Arcanist's_Etcher",
        "Essence",
        "Omen",
        "Disenchanting",
        "Salvage_Bench",
    ],
    "classes_passives": [
        "Character_class",
        "Attribute",
        "Passive_skill_tree",
        "Ascendancy_class",
    ],
    "campaign": [
        "Campaign",
        "Act_1",
        "Act_2",
        "Act_3",
    ],
    "endgame_mapping": [
        "Atlas_of_Worlds",
        "Map_Device",
        "Waystone",
        "Precursor_Tablet",
        "Atlas_passive_skill_tree",
        "Breach",
        "Ritual",
        "Delirium",
        "Expedition",
        "Pinnacle_boss",
        "Citadel",
        "Crisis_Fragment",
    ],
}


def title_to_slug(title: str) -> str:
    slug = title.replace(" ", "_")
    slug = re.sub(r"[^\w\-']+", "", slug, flags=re.UNICODE)
    return slug.lower().replace("'", "")


def canonical_url(title: str) -> str:
    return WIKI_BASE + urllib.parse.quote(title.replace(" ", "_"), safe="/()")


def throttle() -> None:
    time.sleep(REQUEST_DELAY_S)


def api_get(params: dict[str, str], max_retries: int = 6) -> dict[str, Any]:
    params = {**params, "format": "json"}
    url = API_URL + "?" + urllib.parse.urlencode(params)
    last_err: Exception | None = None
    for attempt in range(max_retries):
        throttle()
        req = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
        try:
            with urllib.request.urlopen(req, timeout=90) as resp:
                return json.loads(resp.read().decode("utf-8"))
        except urllib.error.HTTPError as exc:
            last_err = exc
            if exc.code == 429:
                retry_after = exc.headers.get("Retry-After")
                wait = float(retry_after) if retry_after else min(60.0, 2.0**attempt * 2)
                time.sleep(wait)
                continue
            raise
        except (urllib.error.URLError, TimeoutError, json.JSONDecodeError) as exc:
            last_err = exc
            time.sleep(min(30.0, 2.0**attempt))
    if last_err:
        raise last_err
    raise RuntimeError("api_get failed without exception")


def chunked(items: list[str], size: int) -> list[list[str]]:
    return [items[i : i + size] for i in range(0, len(items), size)]


def _title_key(title: str) -> str:
    return title.replace(" ", "_").lower()


def batch_resolve(requested_titles: list[str]) -> dict[str, tuple[str, str]]:
    """Map requested wiki key -> (resolved_title, status)."""
    resolved: dict[str, tuple[str, str]] = {}
    missing_after_query: list[str] = []

    for batch in chunked(requested_titles, BATCH_SIZE):
        data = api_get(
            {
                "action": "query",
                "titles": "|".join(batch),
                "redirects": "1",
            }
        )
        pages = data.get("query", {}).get("pages", {})
        found_by_key: dict[str, str] = {}
        missing_keys: set[str] = set()
        for page in pages.values():
            title = page.get("title", "")
            key = _title_key(title)
            if int(page.get("pageid", -1)) < 0 or page.get("missing") is not None:
                missing_keys.add(key)
            else:
                found_by_key[key] = title

        redirects = data.get("query", {}).get("redirects", [])
        redirect_to: dict[str, str] = {}
        for redir in redirects:
            redirect_to[_title_key(redir["from"])] = redir["to"]

        for req in batch:
            req_key = _title_key(req)
            if req_key in found_by_key:
                resolved[req] = (found_by_key[req_key], "ok")
                continue
            if req_key in redirect_to:
                target = redirect_to[req_key]
                tkey = _title_key(target)
                if tkey in found_by_key:
                    resolved[req] = (found_by_key[tkey], "ok")
                    continue
            if req_key in missing_keys:
                missing_after_query.append(req)
            else:
                missing_after_query.append(req)

    for req in missing_after_query:
        if req in resolved:
            continue
        search = api_get(
            {
                "action": "query",
                "list": "search",
                "srsearch": req.replace("_", " "),
                "srlimit": "3",
            }
        )
        hits = search.get("query", {}).get("search", [])
        if not hits:
            resolved[req] = (req, "missing")
            continue
        best = hits[0]["title"]
        data = api_get({"action": "query", "titles": best, "redirects": "1"})
        pages = data.get("query", {}).get("pages", {})
        page = next(iter(pages.values()))
        if int(page.get("pageid", -1)) < 0:
            resolved[req] = (req, "missing")
        else:
            resolved[req] = (page["title"], "resolved_search")

    return resolved


def batch_fetch_content(titles: list[str]) -> dict[str, tuple[int, str, str]]:
    """Map title -> (pageid, extract_text, wikitext)."""
    out: dict[str, tuple[int, str, str]] = {}
    unique = list(dict.fromkeys(titles))
    for batch in chunked(unique, BATCH_SIZE):
        data = api_get(
            {
                "action": "query",
                "prop": "extracts|revisions",
                "explaintext": "1",
                "exsectionformat": "plain",
                "rvprop": "content",
                "rvslots": "main",
                "titles": "|".join(batch),
                "redirects": "1",
            }
        )
        for page in data.get("query", {}).get("pages", {}).values():
            title = page["title"]
            pageid = int(page["pageid"])
            extract_text = page.get("extract", "")
            wikitext = ""
            revs = page.get("revisions", [])
            if revs:
                slot = revs[0].get("slots", {}).get("main", revs[0])
                wikitext = slot.get("*", "")
            out[title] = (pageid, extract_text, wikitext)
    return out


def main() -> int:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    manifest: list[dict[str, Any]] = []
    errors: list[str] = []

    title_to_category: dict[str, str] = {}
    for cat, titles in CATEGORIES.items():
        for t in titles:
            title_to_category[t] = cat

    all_requested = [t for titles in CATEGORIES.values() for t in titles]

    try:
        resolution = batch_resolve(all_requested)
    except Exception as exc:
        print(f"Resolve failed: {exc}", file=sys.stderr)
        return 1

    ok_titles = [resolution[r][0] for r in all_requested if resolution[r][1] != "missing"]
    try:
        content_by_title = batch_fetch_content(ok_titles)
    except Exception as exc:
        print(f"Content fetch failed: {exc}", file=sys.stderr)
        return 1

    for requested in all_requested:
        category = title_to_category[requested]
        resolved, resolve_status = resolution[requested]
        if resolve_status == "missing":
            manifest.append(
                {
                    "requested": requested,
                    "title": requested,
                    "url": canonical_url(requested),
                    "bytes": 0,
                    "category": category,
                    "status": "missing",
                }
            )
            errors.append(f"missing: {requested}")
            continue

        if resolved not in content_by_title:
            manifest.append(
                {
                    "requested": requested,
                    "title": resolved,
                    "url": canonical_url(resolved),
                    "bytes": 0,
                    "category": category,
                    "status": "error",
                }
            )
            errors.append(f"no content: {requested} -> {resolved}")
            continue

        pageid, extract_text, wikitext = content_by_title[resolved]
        if pageid < 0 or (not extract_text and not wikitext):
            manifest.append(
                {
                    "requested": requested,
                    "title": resolved,
                    "url": canonical_url(resolved),
                    "bytes": 0,
                    "category": category,
                    "status": "empty",
                }
            )
            errors.append(f"empty: {resolved}")
            continue

        record = {
            "title": resolved,
            "pageid": pageid,
            "canonical_url": canonical_url(resolved),
            "extract_text": extract_text,
            "wikitext": wikitext,
            "requested_title": requested,
            "category": category,
        }
        slug = title_to_slug(resolved)
        out_path = OUT_DIR / f"{slug}.json"
        payload = json.dumps(record, ensure_ascii=False, indent=2)
        out_path.write_text(payload + "\n", encoding="utf-8")

        manifest.append(
            {
                "requested": requested,
                "title": resolved,
                "url": canonical_url(resolved),
                "bytes": len(payload.encode("utf-8")),
                "category": category,
                "status": resolve_status,
                "file": f"{slug}.json",
            }
        )

    manifest_path = OUT_DIR / "manifest.json"
    manifest_path.write_text(
        json.dumps(
            {"pages": manifest, "fetched_ok": sum(1 for m in manifest if m.get("bytes", 0) > 0)},
            indent=2,
        )
        + "\n",
        encoding="utf-8",
    )

    ok_count = sum(1 for m in manifest if m.get("bytes", 0) > 0)
    print(f"Wrote {ok_count} pages to {OUT_DIR}")
    if errors:
        print("Issues:", file=sys.stderr)
        for e in errors:
            print(f"  - {e}", file=sys.stderr)
    return 0 if ok_count >= 45 else 1


if __name__ == "__main__":
    raise SystemExit(main())