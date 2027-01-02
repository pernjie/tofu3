#!/usr/bin/env python3
"""Validate game content under data/.

Checks (mirroring how src/ actually loads and resolves content):

  json        Every content file parses as JSON and has an object root.
  schema      Every content file validates against its type's _schema.json
              (data/<type>/_schema.json applies recursively to subdirectories).
  ids         Every definition has an "id"; ids are unique per type.
  assets      res:// paths (and other asset-looking paths) exist on disk.
              Missing art/audio/visual/particle files are WARNINGs (WIP
              placeholder art); other missing resources are ERRORs.
  references  Cross-references resolve: skill ids, status effect ids, guest
              ids, card ids, hero ids, level ids, enhancement skills, and
              "{param}" placeholders resolved the way SkillInstance does. Every
              "{param}" in a skill's effects/conditions must name one of its
              parameters, be overridden by every user, or be a discover
              store_key (persistent_state); anything else is a typo ERROR.
              The derived "{status_stacks}" (SkillParams.STATUS_STACKS) resolves
              only in a skill used solely as a status's granted_skills, and no
              skill may declare a parameter of that name.
  types       Effect types, condition types, trigger types and status
              on_turn_end_effects types are implemented in src/ (parsed from
              the factories, SkillTriggers.ALL and dispatch code, not hard-coded
              here). The skill schema's trigger_type enum must list exactly
              SkillTriggers.ALL (ERROR otherwise). Charge
              ("trigger") statuses have a consume_status_stacks skill, and every
              consume_status_stacks effect knows which status it spends.
  notices     A guest's boss_notice_key (the Hub kōsatsu notice wording) is set only
              on bosses and names a row of locales/en.csv.
  pools       Every hero's shop pool (neutral cards plus its own hero_id cards,
              mirroring ShopSystem) can fill a shop: enough stalls, Food and Joy
              coverage, no empty stall rarity, spells and relics to offer. A
              NOTE per hero lists the exact pool counts by type and rarity.

Severity:
  ERROR    Genuinely broken: will fail or silently do nothing at runtime.
  WARNING  Suspicious; may be intentional or resolved dynamically.
  NOTE     Informational (coverage gaps, unreferenced content).

Exit status: 1 if any ERROR (or any WARNING with --warnings-as-errors),
2 on internal/usage failure, otherwise 0.
"""

from __future__ import annotations

import argparse
import csv
import json
import re
import sys
from collections import defaultdict
from dataclasses import dataclass
from pathlib import Path
from typing import Any, Iterable

try:
    import jsonschema
    from jsonschema.validators import validator_for
except ImportError:  # pragma: no cover - environment problem
    print("ERROR: python package 'jsonschema' is not installed (pip install jsonschema)", file=sys.stderr)
    sys.exit(2)

REPO_ROOT = Path(__file__).resolve().parent.parent
DATA_DIR = REPO_ROOT / "data"
SRC_DIR = REPO_ROOT / "src"
SKILL_TRIGGERS_FILE = SRC_DIR / "skills" / "skill_triggers.gd"
LOCALE_FILE = REPO_ROOT / "locales" / "en.csv"

# Content types loaded by ContentRegistry (src/autoload/content_registry.gd).
CONTENT_TYPES = [
    "heroes", "guests", "stalls", "spells", "relics", "imps", "skills",
    "status_effects", "enhancements", "levels", "runs",
]
# ContentRegistry.get_card_definition() searches these.
CARD_TYPES = ["stalls", "spells", "relics", "imps"]

ASSET_EXTENSIONS = {
    ".png", ".jpg", ".jpeg", ".webp", ".svg", ".bmp", ".tga",
    ".ogg", ".wav", ".mp3",
    ".tscn", ".scn", ".tres", ".res", ".gdshader", ".shader",
    ".ttf", ".otf", ".fnt",
}

# Missing files of these kinds are WIP placeholder art/audio, not broken data:
# the game falls back to placeholder visuals, so they are WARNINGs.
MEDIA_EXTENSIONS = {
    ".png", ".jpg", ".jpeg", ".webp", ".svg", ".bmp", ".tga",
    ".ogg", ".wav", ".mp3",
    ".ttf", ".otf", ".fnt",
}
# A missing file under one of these data keys (any extension, e.g. a particle
# .tscn under "visual") is also presentation-only.
PRESENTATION_KEYS = {"visual", "particle_effect", "sprite_sheet", "icon_path", "portrait_path",
                     "sound", "sfx", "music", "audio"}

# Mirrors src/systems/shop_system.gd: stalls offered per shop, and the rarities a stall roll
# can land on (legendary has no cards: its 2% roll falls back to epic).
SHOP_STALL_OFFERINGS = 3
SHOP_STALL_RARITIES = ["common", "rare", "epic"]
CARD_TYPE_OF = {"stalls": "stall", "spells": "spell", "relics": "relic", "imps": "imp"}
# Mirrors src/targeting/stall_target_filter.gd (Imps' target_filter keys).
STALL_TARGET_FILTER_KEYS = {"need_type", "operation_model", "has_tag", "can_upgrade"}

ERROR, WARNING, NOTE = "ERROR", "WARNING", "NOTE"
CATEGORY_ORDER = ["json", "schema", "ids", "assets", "references", "types", "pools", "coverage"]
CATEGORY_TITLES = {
    "json": "JSON parsing",
    "schema": "Schema validation",
    "ids": "Definition ids",
    "assets": "Asset paths",
    "references": "Cross-references",
    "types": "Effect / condition / trigger types",
    "pools": "Hero shop pools",
    "coverage": "Coverage",
}


@dataclass
class Issue:
    severity: str
    category: str
    file: str
    message: str


@dataclass
class Definition:
    type_name: str
    path: Path
    data: dict

    @property
    def rel(self) -> str:
        return str(self.path.relative_to(REPO_ROOT))

    @property
    def id(self) -> str:
        value = self.data.get("id", "")
        return value if isinstance(value, str) else ""


class Report:
    def __init__(self) -> None:
        self.issues: list[Issue] = []

    def add(self, severity: str, category: str, file: str | Path, message: str) -> None:
        if isinstance(file, Path):
            try:
                file = str(file.relative_to(REPO_ROOT))
            except ValueError:
                file = str(file)
        self.issues.append(Issue(severity, category, file, message))

    def count(self, severity: str) -> int:
        return sum(1 for i in self.issues if i.severity == severity)


# --------------------------------------------------------------------------
# Known types, parsed from src/ so the check tracks the real implementation.
# --------------------------------------------------------------------------

def _match_arms(path: Path, func_name: str | None = None) -> set[str]:
    """Return string literal arms of `match` blocks (`"name":` lines)."""
    if not path.exists():
        return set()
    text = path.read_text(encoding="utf-8")
    if func_name:
        m = re.search(rf"^(?:static )?func {re.escape(func_name)}\(.*?(?=^(?:static )?func |\Z)", text, re.S | re.M)
        text = m.group(0) if m else ""
    return set(re.findall(r'^\s+"([A-Za-z0-9_]+)"\s*:\s*$', text, re.M))


def _dict_literal_keys(path: Path, var_name: str) -> set[str]:
    """Return the string keys of a top-level `static var`/`const` Dictionary literal
    (one `"key": Value,` entry per line, as in the skill effect/condition factories)."""
    if not path.exists():
        return set()
    text = path.read_text(encoding="utf-8")
    m = re.search(rf"^(?:const|static var) {re.escape(var_name)}\b[^=]*=\s*\{{(.*?)^\}}", text, re.S | re.M)
    body = m.group(1) if m else ""
    return set(re.findall(r'^\s+"([A-Za-z0-9_]+)"\s*:', body, re.M))


def _skill_triggers_all(path: Path) -> set[str]:
    """Return the values listed in SkillTriggers.ALL: the identifiers in the
    `const ALL` array, each resolved through its `const NAME := "value"` line."""
    if not path.exists():
        return set()
    text = path.read_text(encoding="utf-8")
    values = dict(re.findall(r'^const ([A-Z0-9_]+)\s*:?=\s*"([a-z0-9_]+)"', text, re.M))
    m = re.search(r"^const ALL\b[^=]*=\s*\[(.*?)^\]", text, re.S | re.M)
    names = re.findall(r"\b([A-Z0-9_]+)\b", m.group(1)) if m else []
    unresolved = [n for n in names if n not in values]
    if unresolved:
        print(f'ERROR: {path.relative_to(REPO_ROOT)}: ALL lists {unresolved} with no `const NAME := "value"` line',
              file=sys.stderr)
        sys.exit(2)
    return {values[n] for n in names}


def load_known_types() -> dict[str, set[str]]:
    effects = _dict_literal_keys(SRC_DIR / "skill_effects" / "skill_effect_factory.gd", "_types")
    conditions = _dict_literal_keys(SRC_DIR / "skill_conditions" / "skill_condition_factory.gd", "_types")
    turn_end = _match_arms(SRC_DIR / "systems" / "status_effect_system.gd", "_tick_effect")

    triggers = _skill_triggers_all(SKILL_TRIGGERS_FILE)
    return {"effect": effects, "condition": conditions, "turn_end": turn_end, "trigger": triggers}


# --------------------------------------------------------------------------
# Loading
# --------------------------------------------------------------------------

def load_schemas(report: Report) -> dict[str, Any]:
    schemas: dict[str, Any] = {}
    for type_name in CONTENT_TYPES:
        schema_path = DATA_DIR / type_name / "_schema.json"
        if not schema_path.exists():
            continue
        try:
            schema = json.loads(schema_path.read_text(encoding="utf-8"))
        except json.JSONDecodeError as exc:
            report.add(ERROR, "json", schema_path, f"schema is not valid JSON: {exc}")
            continue
        cls = validator_for(schema)
        try:
            cls.check_schema(schema)
        except jsonschema.SchemaError as exc:
            report.add(ERROR, "schema", schema_path, f"schema itself is invalid: {exc.message}")
            continue
        schemas[type_name] = cls(schema)
    return schemas


def iter_content_files(type_dir: Path) -> Iterable[Path]:
    """Mirror ContentRegistry._load_directory: *.json not starting with '_',
    recursing into subdirectories not starting with '.'."""
    for path in sorted(type_dir.rglob("*.json")):
        rel_parts = path.relative_to(type_dir).parts
        if any(p.startswith(".") for p in rel_parts[:-1]):
            continue
        if path.name.startswith("_"):
            continue
        yield path


def load_definitions(report: Report, schemas: dict[str, Any]) -> dict[str, list[Definition]]:
    defs: dict[str, list[Definition]] = defaultdict(list)
    known_dirs = set(CONTENT_TYPES)

    for child in sorted(DATA_DIR.iterdir()):
        if child.is_dir() and child.name not in known_dirs and not child.name.startswith("."):
            if any(child.rglob("*.json")):
                report.add(WARNING, "coverage", child,
                           "directory is not a ContentRegistry type; its JSON files are never loaded")

    for type_name in CONTENT_TYPES:
        type_dir = DATA_DIR / type_name
        if not type_dir.is_dir():
            continue
        files = list(iter_content_files(type_dir))
        if files and type_name not in schemas:
            report.add(NOTE, "coverage", type_dir,
                       f"{len(files)} content file(s) but no _schema.json; schema validation skipped")
        for path in files:
            try:
                data = json.loads(path.read_text(encoding="utf-8"))
            except (json.JSONDecodeError, UnicodeDecodeError) as exc:
                report.add(ERROR, "json", path, f"invalid JSON: {exc}")
                continue
            if not isinstance(data, dict):
                report.add(ERROR, "json", path, "root must be a JSON object (ContentRegistry rejects it)")
                continue
            d = Definition(type_name, path, data)
            defs[type_name].append(d)

            validator = schemas.get(type_name)
            if validator is not None:
                for err in sorted(validator.iter_errors(data), key=lambda e: list(e.absolute_path)):
                    loc = "/".join(str(p) for p in err.absolute_path) or "<root>"
                    report.add(ERROR, "schema", path, f"{loc}: {err.message}")

            schema_ref = data.get("$schema")
            if isinstance(schema_ref, str) and not schema_ref.startswith(("http://", "https://")):
                if not (path.parent / schema_ref).resolve().exists():
                    report.add(WARNING, "schema", path, f'"$schema" points to missing file: {schema_ref}')
    return defs


# --------------------------------------------------------------------------
# Checks
# --------------------------------------------------------------------------

def check_ids(report: Report, defs: dict[str, list[Definition]]) -> dict[str, dict[str, Definition]]:
    index: dict[str, dict[str, Definition]] = {t: {} for t in CONTENT_TYPES}
    for type_name, items in defs.items():
        for d in items:
            if not d.id:
                report.add(ERROR, "ids", d.path, 'missing or empty "id"')
                continue
            if d.id in index[type_name]:
                other = index[type_name][d.id]
                report.add(ERROR, "ids", d.path,
                           f'duplicate {type_name} id "{d.id}" (also in {other.rel}); one silently overrides the other')
                continue
            index[type_name][d.id] = d
            if d.id != d.path.stem:
                report.add(WARNING, "ids", d.path, f'id "{d.id}" does not match filename "{d.path.stem}"')
    # Card ids share one namespace in get_card_definition().
    seen: dict[str, str] = {}
    for t in CARD_TYPES:
        for cid, d in index[t].items():
            if cid in seen:
                report.add(ERROR, "ids", d.path,
                           f'card id "{cid}" collides with {seen[cid]}; get_card_definition() returns the first match')
            else:
                seen[cid] = d.rel
    return index


def _walk_strings(obj: Any, path: str = "") -> Iterable[tuple[str, str]]:
    if isinstance(obj, dict):
        for k, v in obj.items():
            yield from _walk_strings(v, f"{path}/{k}" if path else str(k))
    elif isinstance(obj, list):
        for i, v in enumerate(obj):
            yield from _walk_strings(v, f"{path}[{i}]")
    elif isinstance(obj, str):
        yield path, obj


def check_assets(report: Report, defs: dict[str, list[Definition]]) -> int:
    checked = 0
    for items in defs.values():
        for d in items:
            for loc, value in _walk_strings(d.data):
                if loc == "$schema" or not value:
                    continue
                if value.startswith("user://"):
                    continue
                if value.startswith("res://"):
                    target = REPO_ROOT / value[len("res://"):]
                elif Path(value).suffix.lower() in ASSET_EXTENSIONS and "/" in value and " " not in value:
                    target = (d.path.parent / value).resolve()
                else:
                    continue
                checked += 1
                if not target.exists():
                    if _is_presentation_asset(loc, value):
                        report.add(WARNING, "assets", d.path,
                                   f"{loc}: missing art/audio asset (placeholder?): {value}")
                    else:
                        report.add(ERROR, "assets", d.path, f"{loc}: referenced file does not exist: {value}")
    return checked


def _is_presentation_asset(loc: str, value: str) -> bool:
    """True for art/audio/visual/particle files, whose absence only affects
    presentation (WIP placeholder art), not game logic."""
    if Path(value).suffix.lower() in MEDIA_EXTENSIONS:
        return True
    keys = {re.sub(r"\[\d+\]$", "", part) for part in loc.split("/")}
    return bool(keys & PRESENTATION_KEYS)


def _skill_entries(d: Definition) -> Iterable[tuple[str, dict]]:
    """Yield (location, entry) for every skill reference with parameters,
    matching how instance classes read skill lists."""
    def norm(entry: Any) -> dict | None:
        if isinstance(entry, dict):
            return entry
        if isinstance(entry, str):
            return {"skill_id": entry}
        return None

    data = d.data
    lists: list[tuple[str, Any]] = []
    if d.type_name in ("guests", "stalls", "relics", "spells"):
        lists.append(("skills", data.get("skills", [])))
    if d.type_name == "stalls":
        for i, tier in enumerate(data.get("tiers", []) or []):
            if isinstance(tier, dict):
                lists.append((f"tiers[{i}]/skills", tier.get("skills", [])))
    if d.type_name == "status_effects":
        lists.append(("granted_skills", data.get("granted_skills", [])))
    if d.type_name == "enhancements":
        lists.append(("added_skills", data.get("added_skills", [])))
    for loc, lst in lists:
        if not isinstance(lst, list):
            continue
        for i, entry in enumerate(lst):
            e = norm(entry)
            if e is not None:
                yield f"{loc}[{i}]", e


# Effect keys that hold nested blocks, run by the effect itself (BanishEffect).
NESTED_EFFECT_KEYS = ("fallback_effects",)
NESTED_CONDITION_KEYS = ("conditions",)


def _blocks(data: dict, key: str) -> Iterable[tuple[str, str, dict]]:
    """Yield (kind, location, block) for the effect or condition list under key,
    kind being "effects" or "conditions", recursing into blocks nested in effects
    (an effect's own conditions and fallback_effects)."""
    for i, block in enumerate(data.get(key, []) or []):
        if not isinstance(block, dict):
            continue
        loc = f"{key}[{i}]"
        kind = "conditions" if key in NESTED_CONDITION_KEYS else "effects"
        yield kind, loc, block
        if kind != "effects":
            continue
        for sub in NESTED_EFFECT_KEYS + NESTED_CONDITION_KEYS:
            for sub_kind, sub_loc, sub_block in _blocks(block, sub):
                yield sub_kind, f"{loc}/{sub_loc}", sub_block


def _block_strings(block: dict, kind: str) -> Iterable[tuple[str, str]]:
    """Yield (location, value) for every string in one effect or condition block,
    at any depth, skipping the nested blocks _blocks() yields on their own."""
    skip = NESTED_EFFECT_KEYS + NESTED_CONDITION_KEYS if kind == "effects" else ()

    def walk(value: Any, loc: str) -> Iterable[tuple[str, str]]:
        if isinstance(value, str):
            yield loc, value
        elif isinstance(value, dict):
            for k, v in value.items():
                yield from walk(v, f"{loc}/{k}" if loc else k)
        elif isinstance(value, list):
            for i, v in enumerate(value):
                yield from walk(v, f"{loc}[{i}]")

    for key, value in block.items():
        if key not in skip:
            yield from walk(value, key)


PLACEHOLDER = re.compile(r"^\{([A-Za-z0-9_]+)\}$")
# Derived reference (SkillParams.STATUS_STACKS): SkillInstance.get_parameter fills it
# with the stacks of the status that granted the skill. Never a declared parameter.
STATUS_STACKS_REF = "status_stacks"
# "{param}" or the plural form "{param|singular|plural}" (SkillDefinition.format_description)
DESCRIPTION_TOKEN = re.compile(r"\{([A-Za-z0-9_]+)(?:\|[^{}|]*\|[^{}|]*)?\}")

# (effect/condition type or None for any, field, target content type, resolves "{param}")
EFFECT_REFS = [
    ("apply_status", "status_id", "status_effects", True),
    ("spawn_next_from_queue", "status_id", "status_effects", True),
    ("modify_reputation", "per_stack_of", "status_effects", True),
    ("consume_status_stacks", "status_id", "status_effects", True),
    ("entry_wait", "status_id", "status_effects", True),
    ("summon_guest", "guest_id", "guests", True),
    ("add_to_beast_queue", "guest_id", "guests", True),
    ("discover", "pool", "guests", True),
    ("summon_beast_choice", "pool", "guests", True),
]
CONDITION_REFS = [
    ("has_status", "status_id", "status_effects", False),
]


def check_references(report: Report, defs: dict[str, list[Definition]],
                     index: dict[str, dict[str, Definition]]) -> tuple[int, set[str]]:
    checked = 0
    referenced_skills: set[str] = set()
    # skill id -> list of (definition, location, parameter overrides)
    skill_users: dict[str, list[tuple[Definition, str, dict]]] = defaultdict(list)

    def ref(d: Definition, loc: str, type_name: str, value: Any, what: str | None = None) -> None:
        nonlocal checked
        if not isinstance(value, str) or value == "":
            return
        checked += 1
        if value not in index[type_name]:
            report.add(ERROR, "references", d.path,
                       f'{loc}: unknown {what or type_name} id "{value}"')

    def param_values(skill: Definition, raw: Any) -> list[tuple[str, Any]]:
        """[(origin, value)] a value can take: itself, or for a "{param}" reference
        the skill's default and every user's override."""
        match = PLACEHOLDER.match(raw) if isinstance(raw, str) else None
        if not match:
            return [("", raw)]
        name = match.group(1)
        out: list[tuple[str, Any]] = []
        params = skill.data.get("parameters", {}) or {}
        if name in params:
            pdef = params[name]
            out.append(("default", pdef.get("default") if isinstance(pdef, dict) else pdef))
        for user, uloc, overrides in skill_users.get(skill.id, []):
            if name in overrides:
                out.append((f"override in {user.rel}:{uloc}", overrides[name]))
        return out

    def check_param_reference(d: Definition, skill: Definition | None, loc: str, raw: str, name: str,
                              kind: str) -> None:
        """A reference no parameter, override or persistent_state key can fill is a
        typo: a condition reads it as 0 (SkillParams AS_ZERO, push_error), an effect
        falls back to its default."""
        if skill is None:
            report.add(ERROR, "references", d.path,
                       f'{loc}: placeholder "{raw}" cannot resolve in a spell effect (spells run with no SkillInstance)')
            return
        if name in (skill.data.get("parameters", {}) or {}):
            return
        users = skill_users.get(skill.id, [])
        if name == STATUS_STACKS_REF:
            not_granted = [f"{u.rel}:{uloc}" for u, uloc, _o in users
                           if u.type_name != "status_effects" or not uloc.startswith("granted_skills")]
            if not users or not_granted:
                report.add(ERROR, "references", d.path,
                           f'{loc}: "{raw}" is the stacks of the status that granted the skill; it '
                           f"resolves only in a status's granted_skills, but this skill is "
                           f"{'used by ' + ', '.join(not_granted) if not_granted else 'granted by no status'}")
            return
        overridden = sum(1 for _u, _l, overrides in users if name in overrides)
        if users and overridden == len(users):
            return
        if name in persistent_keys:
            report.add(WARNING, "references", d.path,
                       f'{loc}: "{raw}" has no default in parameters and is not overridden by every user; '
                       f"it can only resolve from owner persistent_state at runtime (a discover store_key)")
            return
        reads_as = "0 (condition)" if kind == "conditions" else "the effect's default"
        partly = f" (overridden by {overridden} of {len(users)} users)" if overridden else ""
        report.add(ERROR, "references", d.path,
                   f'{loc}: "{raw}" names no parameter of this skill{partly} and no discover store_key; '
                   f"it would resolve to {reads_as} at runtime (typo?)")

    # --- Skill references (instances skip unknown skill ids with no error) ---
    for items in defs.values():
        for d in items:
            for loc, entry in _skill_entries(d):
                sid = entry.get("skill_id", "")
                if not isinstance(sid, str) or not sid:
                    report.add(ERROR, "references", d.path, f"{loc}: skill entry has no skill_id")
                    continue
                referenced_skills.add(sid)
                ref(d, f"{loc}/skill_id", "skills", sid, "skill")
                params = entry.get("parameters", {})
                skill_users[sid].append((d, loc, params if isinstance(params, dict) else {}))

    # --- Heroes: starting deck, exclusive cards ---
    card_ids = set().union(*(index[t].keys() for t in CARD_TYPES))
    for d in defs.get("heroes", []):
        for i, entry in enumerate(d.data.get("starting_deck", []) or []):
            cid = entry.get("card_id", "") if isinstance(entry, dict) else ""
            checked += 1
            if cid not in card_ids:
                report.add(ERROR, "references", d.path,
                           f'starting_deck[{i}]/card_id: unknown card id "{cid}" (not a stall/spell/relic/imp)')
        for i, cid in enumerate(d.data.get("exclusive_cards", []) or []):
            checked += 1
            if cid not in card_ids:
                report.add(ERROR, "references", d.path, f'exclusive_cards[{i}]: unknown card id "{cid}"')
        # Mechanic ids key RunState.level_plan.mechanics and their GameRng streams. The
        # script path is checked by the assets pass; its parameters by the script itself
        # (HeroMechanic.get_parameter_errors, test_hero_mechanics.gd).
        mechanic_ids: set[str] = set()
        for i, entry in enumerate(d.data.get("mechanics", []) or []):
            mid = entry.get("id", "") if isinstance(entry, dict) else ""
            checked += 1
            if mid in mechanic_ids:
                report.add(ERROR, "references", d.path, f'mechanics[{i}]/id: duplicate mechanic id "{mid}"')
            mechanic_ids.add(mid)

    # --- hero_id on cards / enhancements: "" (neutral) or a hero in data/heroes/ ---
    for t in CARD_TYPES + ["enhancements"]:
        for d in defs.get(t, []):
            hero = d.data.get("hero_id", "")
            if not isinstance(hero, str):
                checked += 1
                report.add(ERROR, "references", d.path, f'hero_id: must be a string ("" = neutral), got {hero!r}')
                continue
            ref(d, "hero_id", "heroes", hero, "hero")

    # --- A hero's starting deck and exclusive cards never belong to another hero ---
    for d in defs.get("heroes", []):
        entries = [(f"starting_deck[{i}]", e.get("card_id", "")) for i, e in
                   enumerate(d.data.get("starting_deck", []) or []) if isinstance(e, dict)]
        entries += [(f"exclusive_cards[{i}]", cid) for i, cid in enumerate(d.data.get("exclusive_cards", []) or [])]
        for loc, cid in entries:
            card = next((index[t][cid] for t in CARD_TYPES if cid in index[t]), None)
            if card is None:
                continue  # reported above
            owner = card.data.get("hero_id", "")
            checked += 1
            if loc.startswith("exclusive") and owner != d.id:
                report.add(ERROR, "references", d.path,
                           f'{loc}: "{cid}" has hero_id "{owner}"; an exclusive card needs hero_id "{d.id}"')
            elif owner not in ("", d.id):
                report.add(ERROR, "references", d.path,
                           f'{loc}: "{cid}" is a {owner} card (hero_id "{owner}")')

    # --- Levels: guest groups, bosses ---
    for d in defs.get("levels", []):
        for gi, group in enumerate(d.data.get("guest_groups", []) or []):
            if not isinstance(group, dict):
                continue
            for i, gid in enumerate(group.get("guests", []) or []):
                ref(d, f"guest_groups[{gi}]/guests[{i}]", "guests", gid, "guest")
        boss = d.data.get("boss_guests", [])
        bosses = [boss] if isinstance(boss, str) else (boss or [])
        for i, gid in enumerate(bosses):
            ref(d, f"boss_guests[{i}]", "guests", gid, "guest")

    # --- Runs: act levels and boss levels, act lanes within the board ---
    for d in defs.get("runs", []):
        board = d.data.get("board", {})
        max_lanes = len(board.get("lanes", []) or []) if isinstance(board, dict) else 0
        for ai, act in enumerate(d.data.get("acts", []) or []):
            if not isinstance(act, dict):
                continue
            active_lanes = act.get("active_lanes")
            if isinstance(active_lanes, int) and active_lanes > max_lanes:
                report.add(ERROR, "references", d.path,
                           f"acts[{ai}]/active_lanes: {active_lanes} lanes open but board defines {max_lanes}")
            for i, lid in enumerate(act.get("levels", []) or []):
                ref(d, f"acts[{ai}]/levels[{i}]", "levels", lid, "level")
            ref(d, f"acts[{ai}]/boss", "levels", act.get("boss", ""), "level")

    # --- Imps: their status ---
    for d in defs.get("imps", []):
        ref(d, "status", "status_effects", d.data.get("status", ""), "status effect")

    # --- Spell target filters ---
    for d in defs.get("spells", []):
        tf = d.data.get("target_filter", {})
        if isinstance(tf, dict):
            ref(d, "target_filter/has_status", "status_effects", tf.get("has_status", ""), "status effect")

    # --- Every "{param}" reference names something it can resolve from ---
    # SkillInstance.get_parameter: instance override, then the skill's parameters,
    # then the owner's persistent_state. Only discover writes persistent_state
    # (GameSession stores the choice under its store_key, default "discovered_choice").
    persistent_keys: set[str] = set()
    for d in defs.get("skills", []):
        for _kind, _loc, block in _blocks(d.data, "effects"):
            if block.get("type") == "discover":
                for _origin, key in param_values(d, block.get("store_key", "discovered_choice")):
                    if isinstance(key, str):
                        persistent_keys.add(key)

    for d in defs.get("skills", []) + defs.get("spells", []):
        skill = d if d.type_name == "skills" else None
        for key in ("effects", "conditions"):
            for kind, loc, block in _blocks(d.data, key):
                for field_loc, raw in _block_strings(block, kind):
                    match = PLACEHOLDER.match(raw)
                    if match:
                        checked += 1
                        check_param_reference(d, skill, f"{loc}/{field_loc}", raw, match.group(1), kind)

    # --- Effect / condition fields, with {param} resolution ---
    def candidate_values(skill: Definition | None, raw: Any) -> list[tuple[str, Any]]:
        """Return [(origin, value)] the way SkillInstance.get_parameter resolves
        (unresolvable references are reported by check_param_reference)."""
        if not (isinstance(raw, str) and PLACEHOLDER.match(raw)):
            return [("", raw)]
        return param_values(skill, raw) if skill is not None else []

    def check_field(d: Definition, skill: Definition | None, loc: str, block: dict,
                    field: str, target: str, resolves: bool) -> None:
        if field not in block:
            return
        raw = block[field]
        values = candidate_values(skill, raw) if resolves else [("", raw)]
        for origin, value in values:
            suffix = f" ({origin})" if origin else ""
            items = value if isinstance(value, list) else [value]
            for item in items:
                if isinstance(item, str) and item:
                    ref(d, f"{loc}/{field}{suffix}", target, item)
            if field == "pool" and block.get("type") == "summon_beast_choice":
                for item in items:
                    g = index["guests"].get(item) if isinstance(item, str) else None
                    if g is not None and not g.data.get("is_mythical_beast", False):
                        report.add(WARNING, "references", d.path,
                                   f'{loc}/pool{suffix}: "{item}" is not a mythical beast (is_mythical_beast != true)')

    def scan_blocks(d: Definition, skill: Definition | None, key: str) -> None:
        for kind, loc, block in _blocks(d.data, key):
            table = CONDITION_REFS if kind == "conditions" else EFFECT_REFS
            for btype, field, target, resolves in table:
                if btype is None or block.get("type") == btype:
                    check_field(d, skill, loc, block, field, target, resolves)

    for d in defs.get("skills", []):
        scan_blocks(d, d, "effects")
        scan_blocks(d, d, "conditions")
        # set_state target_skill_id: sibling skill on the same owner (raw value).
        for i, eff in enumerate(d.data.get("effects", []) or []):
            if isinstance(eff, dict) and eff.get("type") == "set_state" and eff.get("target_skill_id"):
                ref(d, f"effects[{i}]/target_skill_id", "skills", eff["target_skill_id"], "skill")
        # Aura skills: AuraSystem reads skill.get_parameter("status_effect_id").
        if d.data.get("trigger_type") == "aura":
            params = d.data.get("parameters", {}) or {}
            values: list[tuple[str, Any]] = []
            if "status_effect_id" in params:
                p = params["status_effect_id"]
                values.append(("default", p.get("default") if isinstance(p, dict) else p))
            for user, uloc, overrides in skill_users.get(d.id, []):
                if "status_effect_id" in overrides:
                    values.append((f"override in {user.rel}:{uloc}", overrides["status_effect_id"]))
            if not values:
                report.add(ERROR, "references", d.path,
                           "aura skill has no status_effect_id parameter (AuraSystem will skip it)")
            for origin, value in values:
                ref(d, f"parameters/status_effect_id ({origin})", "status_effects", value, "status effect")

    for d in defs.get("spells", []):
        scan_blocks(d, None, "effects")

    return checked, referenced_skills


def check_types(report: Report, defs: dict[str, list[Definition]], known: dict[str, set[str]]) -> int:
    checked = 0
    index_skills = {d.data.get("id"): d for d in defs.get("skills", [])}
    for kind, src in [("effect", "src/skill_effects/skill_effect_factory.gd"),
                      ("condition", "src/skill_conditions/skill_condition_factory.gd"),
                      ("turn_end", "src/systems/status_effect_system.gd"),
                      ("trigger", "src/skills/skill_triggers.gd")]:
        if not known[kind]:
            report.add(ERROR, "types", src, f"could not extract known {kind} types from source; check skipped")

    def check(d: Definition, loc: str, value: Any, kind: str, label: str, src: str) -> None:
        nonlocal checked
        if not known[kind]:
            return
        checked += 1
        if not isinstance(value, str) or value not in known[kind]:
            report.add(ERROR, "types", d.path, f'{loc}: unknown {label} "{value}" (not handled in {src})')

    def check_blocks(d: Definition, key: str) -> None:
        for kind, loc, block in _blocks(d.data, key):
            if kind == "conditions":
                check(d, f"{loc}/type", block.get("type", ""), "condition", "condition type",
                      "SkillConditionFactory")
            else:
                check(d, f"{loc}/type", block.get("type", ""), "effect", "effect type", "SkillEffectFactory")

    for d in defs.get("skills", []):
        check(d, "trigger_type", d.data.get("trigger_type", "passive"), "trigger", "trigger_type",
              "SkillTriggers.ALL")
        # Card text placeholders are filled from parameters (SkillDefinition.format_description)
        params = d.data.get("parameters", {}) or {}
        if STATUS_STACKS_REF in params:
            report.add(ERROR, "types", d.path,
                       f'parameters: "{STATUS_STACKS_REF}" is reserved (SkillParams.STATUS_STACKS, '
                       f"the granting status's stacks); rename the parameter")
        for token in DESCRIPTION_TOKEN.findall(d.data.get("description", "") or ""):
            checked += 1
            if token not in params:
                report.add(ERROR, "types", d.path,
                           f'description: placeholder "{{{token}}}" names no parameter of this skill')
        check_blocks(d, "effects")
        check_blocks(d, "conditions")
        # A once-per-serve bonus goes into service_result.serve_bonus (ModifyFulfillmentEffect)
        for _kind, loc, block in _blocks(d.data, "effects"):
            if block.get("once_per_serve") and d.data.get("trigger_type") != "on_pre_serve":
                report.add(ERROR, "types", d.path,
                           f"{loc}: once_per_serve only applies to on_pre_serve (service_result.serve_bonus)")
    # An enhancement's own text is filled from its added skills' parameters
    # (EnhancementDefinition.get_description): each placeholder must name one of them.
    for d in defs.get("enhancements", []):
        skill_params: set[str] = set()
        for skill_id in d.data.get("added_skills", []) or []:
            skill = index_skills.get(skill_id)
            if skill:
                skill_params.update((skill.data.get("parameters", {}) or {}).keys())
        for token in DESCRIPTION_TOKEN.findall(d.data.get("description", "") or ""):
            checked += 1
            if token not in skill_params:
                report.add(ERROR, "types", d.path,
                           f'description: placeholder "{{{token}}}" names no parameter of its added skills')
    for d in defs.get("spells", []):
        check_blocks(d, "effects")
    for d in defs.get("status_effects", []):
        for i, e in enumerate(d.data.get("on_turn_end_effects", []) or []):
            if isinstance(e, dict):
                check(d, f"on_turn_end_effects[{i}]/type", e.get("type", ""), "turn_end",
                      "on_turn_end effect type", "StatusEffectSystem._tick_effect")
        # on_turn_end_effects only run for time statuses (StatusEffectSystem._tick_effect).
        if d.data.get("on_turn_end_effects") and d.data.get("stack_type", "time") != "time":
            report.add(WARNING, "types", d.path,
                       f'on_turn_end_effects only run for stack_type "time" (this is '
                       f'"{d.data.get("stack_type")}"); these effects do nothing')
        # A hidden status is never shown (StatusEffectDefinition.hidden): no player-facing text
        # for it or for the skills it grants.
        if d.data.get("hidden"):
            for key in ("display_name_key", "description_key"):
                if d.data.get(key):
                    report.add(ERROR, "types", d.path, f"{key}: a hidden status has no player-facing text")
            for g in d.data.get("granted_skills", []) or []:
                skill = index_skills.get(g.get("skill_id", "")) if isinstance(g, dict) else None
                if skill and any(skill.data.get(k) for k in ("description", "display_name_key", "description_key")):
                    report.add(ERROR, "types", skill.path,
                               f"granted by hidden status {d.data.get('id')}: an internal skill has no card text")
        # on_apply_effects / on_remove_effects are parsed but never executed by src/.
        for key in ("on_apply_effects", "on_remove_effects"):
            if d.data.get(key):
                report.add(WARNING, "types", d.path,
                           f"{key} is non-empty but no code in src/ executes {key}; these effects do nothing")
    return checked


def check_trigger_schema(report: Report, schemas: dict[str, Any], known: dict[str, set[str]]) -> int:
    """The skill schema's trigger_type enum and SkillTriggers.ALL must list the
    same triggers. A mismatch is an ERROR: the schema would reject a trigger the
    engine fires (editor validation, gate 3's schema check), or accept one it never
    fires (a skill that silently never runs). Add a new trigger to both."""
    validator = schemas.get("skills")
    if validator is None or not known["trigger"]:
        return 0
    enum = validator.schema.get("properties", {}).get("trigger_type", {}).get("enum")
    if not isinstance(enum, list):
        return 0
    path = DATA_DIR / "skills" / "_schema.json"
    missing = sorted(known["trigger"] - set(enum))
    extra = sorted(set(enum) - known["trigger"])
    if missing:
        report.add(ERROR, "types", path,
                   f"trigger_type enum lacks {len(missing)} trigger(s) in SkillTriggers.ALL: {', '.join(missing)}")
    if extra:
        report.add(ERROR, "types", path,
                   f"trigger_type enum lists {len(extra)} trigger(s) not in SkillTriggers.ALL: {', '.join(extra)}")
    return 1


def check_charge_statuses(report: Report, index: dict[str, dict[str, Definition]]) -> int:
    """Trigger-consumed ("trigger") statuses only lose stacks through a
    consume_status_stacks effect, so check every such status has one, and that every
    consume_status_stacks effect knows which status it spends."""
    checked = 0
    granted_by: dict[str, list[str]] = defaultdict(list)  # skill id -> granting status ids
    for sid, d in index["status_effects"].items():
        for g in d.data.get("granted_skills", []) or []:
            if isinstance(g, dict) and g.get("skill_id"):
                granted_by[g["skill_id"]].append(sid)

    spends: dict[str, set[str]] = defaultdict(set)  # status id -> skills that spend it
    for skill_id, d in index["skills"].items():
        for _kind, loc, block in _blocks(d.data, "effects"):
            if block.get("type") != "consume_status_stacks":
                continue
            checked += 1
            explicit = block.get("status_id")
            if explicit and not PLACEHOLDER.match(str(explicit)):
                spends[str(explicit)].add(skill_id)
            elif not explicit:
                if not granted_by.get(skill_id):
                    report.add(ERROR, "types", d.path,
                               f"{loc}: consume_status_stacks has no status_id and no status grants "
                               f"this skill, so it has no status to spend")
                for status_id in granted_by.get(skill_id, []):
                    spends[status_id].add(skill_id)
            if block.get("unless_blocked_by_other") and d.data.get("trigger_type") != "on_pre_enter_stall":
                report.add(WARNING, "types", d.path,
                           f"{loc}: unless_blocked_by_other only applies to on_pre_enter_stall "
                           f"(entry_result.blocked_by); it does nothing on {d.data.get('trigger_type')}")

    for sid, d in sorted(index["status_effects"].items()):
        if d.data.get("stack_type") != "trigger":
            continue
        checked += 1
        if not spends.get(sid):
            report.add(ERROR, "types", d.path,
                       'stack_type "trigger" but no skill spends its stacks (add a consume_status_stacks '
                       'effect to a granted skill); it would never expire')
    return checked


def check_imps(report: Report, defs: dict[str, list[Definition]], index: dict[str, dict[str, Definition]]) -> int:
    """An Imp's status is its rule and ImpSystem is its only source: stall-only, not
    cleansable, shown (not hidden), passive with max_stacks "unlimited" (one stack per Imp on
    the stall), used by exactly one Imp, and applied by nothing else (no effect, aura, hero
    mechanic or other data names it, except conditions that check for it and card ids, which
    may match the status id). The target_filter
    uses StallTargetFilter's keys."""
    checked = 0
    owners: dict[str, list[Definition]] = defaultdict(list)
    for d in defs.get("imps", []):
        tf = d.data.get("target_filter", {}) or {}
        for key in tf:
            checked += 1
            if key not in STALL_TARGET_FILTER_KEYS:
                report.add(ERROR, "references", d.path,
                           f'target_filter/{key}: not a stall target filter key ({", ".join(sorted(STALL_TARGET_FILTER_KEYS))})')
        sid = d.data.get("status", "")
        if sid in index["status_effects"]:
            owners[sid].append(d)
    for sid, imps in sorted(owners.items()):
        status = index["status_effects"][sid]
        checked += 1
        if len(imps) > 1:
            report.add(ERROR, "references", status.path,
                       f'status of {len(imps)} Imps ({", ".join(i.id for i in imps)}); each Imp needs its own')
        data = status.data
        problems = []
        if data.get("applicable_to") != ["stall"]:
            problems.append('"applicable_to" must be ["stall"]')
        if data.get("cleansable", True) is not False:
            problems.append('"cleansable" must be false')
        if data.get("hidden", False):
            problems.append("it must not be hidden")
        if data.get("stack_type") != "passive":
            problems.append('"stack_type" must be "passive"')
        if data.get("max_stacks") != "unlimited":
            problems.append('"max_stacks" must be "unlimited" (one stack per Imp on the stall)')
        for problem in problems:
            report.add(ERROR, "references", status.path, f"Imp status ({imps[0].id}): {problem}")
        for t in CONTENT_TYPES:
            for other in defs.get(t, []):
                if (t == "imps" and other in imps) or (t == "status_effects" and other.id == sid):
                    continue
                for loc, value in _walk_strings(other.data):
                    if value != sid or loc == "id" or "conditions" in loc or loc.startswith("tags") \
                            or loc.endswith("card_id") or loc.startswith("exclusive_cards"):
                        continue  # an Imp card and its status may share the id
                    checked += 1
                    report.add(ERROR, "references", other.path,
                               f'{loc}: names Imp status "{sid}"; only its Imp ({imps[0].id}) may put it on a stall')
    return checked


def hero_pool(index: dict[str, dict[str, Definition]], hero_id: str) -> dict[str, list[Definition]]:
    """The shopable cards and enhancements hero_id's shop draws from, by card type
    (ShopSystem._build_pool / ShopSystem.is_in_hero_pool: neutral "" plus hero_id's own)."""
    pool: dict[str, list[Definition]] = {"stall": [], "spell": [], "relic": [], "enhancement": []}
    for t in CARD_TYPES + ["enhancements"]:
        for _cid, d in sorted(index[t].items()):
            if d.data.get("shopable", True) is False or d.data.get("hero_id", "") not in ("", hero_id):
                continue
            pool[CARD_TYPE_OF.get(t, "enhancement")].append(d)
    return pool


def check_hero_pools(report: Report, index: dict[str, dict[str, Definition]]) -> int:
    """Every hero's shop can fill its slots: SHOP_STALL_OFFERINGS distinct stalls, at least one
    Food and one Joy stall (ShopSystem._ensure_need_coverage swaps one in), every stall rarity
    stocked (an empty one silently re-rolls into the next lower rarity), and spells / relics for
    the extra slot. Adds a NOTE per hero with the exact pool counts."""
    checked = 0

    def serves(d: Definition, need: str) -> bool:
        return d.data.get("need_type") in (need, "any")

    for hero_id, hd in sorted(index["heroes"].items()):
        pool = hero_pool(index, hero_id)
        stalls = pool["stall"]
        checked += 1
        if len(stalls) < SHOP_STALL_OFFERINGS:
            report.add(ERROR, "pools", hd.path, f"shop pool has {len(stalls)} stall(s); every shop offers "
                       f"{SHOP_STALL_OFFERINGS}, so slots would stay empty")
        for need in ("food", "joy"):
            if not any(serves(d, need) for d in stalls):
                report.add(ERROR, "pools", hd.path, f"shop pool has no {need} stall; shops can't offer both needs")
            elif not any(serves(d, need) and d.data.get("rarity") == "common" for d in stalls):
                report.add(WARNING, "pools", hd.path,
                           f"shop pool has no common {need} stall; {need} comes only from rare or rarer rolls")
        for rarity in SHOP_STALL_RARITIES:
            if not any(d.data.get("rarity") == rarity for d in stalls):
                report.add(WARNING, "pools", hd.path,
                           f"shop pool has no {rarity} stall; {rarity} rolls fall back to a lower rarity")
        for kind in ("spell", "relic"):
            if not pool[kind]:
                report.add(WARNING, "pools", hd.path, f"shop pool has no {kind}s for the extra slot")

        def by_rarity(defs: list[Definition]) -> str:
            counts: dict[str, int] = defaultdict(int)
            for d in defs:
                counts[d.data.get("rarity", "common")] += 1
            return ", ".join(f"{r} {counts[r]}" for r in ["common", "rare", "epic", "legendary"] if counts[r])

        own = sum(1 for defs in pool.values() for d in defs if d.data.get("hero_id", "") == hero_id)
        common = [d for d in stalls if d.data.get("rarity") == "common"]
        report.add(NOTE, "pools", hd.path,
                   f"{hero_id} shop pool ({own} hero cards): stalls {len(stalls)} ({by_rarity(stalls)}; common Food "
                   f"{sum(serves(d, 'food') for d in common)}, common Joy {sum(serves(d, 'joy') for d in common)}), "
                   f"relics {len(pool['relic'])} ({by_rarity(pool['relic'])}), "
                   f"spells {len(pool['spell'])} ({by_rarity(pool['spell'])}), "
                   f"enhancements {len(pool['enhancement'])} ({by_rarity(pool['enhancement'])})")
    return checked


def _locale_keys() -> set[str]:
    """Keys (first column) of locales/en.csv; empty when the file is missing."""
    if not LOCALE_FILE.is_file():
        return set()
    with LOCALE_FILE.open(encoding="utf-8", newline="") as handle:
        return {row[0] for row in csv.reader(handle) if row and row[0] and row[0] != "keys"}


def check_boss_notices(report: Report, defs: dict[str, list[Definition]]) -> int:
    """boss_notice_key: bosses only, and a real locales/en.csv row (BossNotice falls back to the
    default wording at runtime, so a typo would silently lose the boss's own notice)."""
    keys = _locale_keys()
    checked = 0
    for d in defs.get("guests", []):
        key = d.data.get("boss_notice_key")
        if key is None:
            continue
        checked += 1
        if not d.data.get("is_boss", False):
            report.add(ERROR, "references", d.path, f'boss_notice_key "{key}" on a guest that is not a boss')
        if key not in keys:
            report.add(ERROR, "references", d.path, f'boss_notice_key "{key}" has no row in locales/en.csv')
    return checked


def check_unreferenced(report: Report, index: dict[str, dict[str, Definition]], referenced_skills: set[str]) -> None:
    for sid, d in sorted(index["skills"].items()):
        if sid not in referenced_skills:
            report.add(NOTE, "coverage", d.path, f'skill "{sid}" is not referenced by any data file')


# --------------------------------------------------------------------------
# Output
# --------------------------------------------------------------------------

def print_report(report: Report, defs: dict[str, list[Definition]], stats: dict[str, int],
                 show_notes: bool, use_color: bool) -> None:
    def c(code: str, s: str) -> str:
        return f"\033[{code}m{s}\033[0m" if use_color else s

    sev_color = {ERROR: "31;1", WARNING: "33", NOTE: "36"}
    print(c("1", "Data validation report"))
    print(f"  data dir: {DATA_DIR.relative_to(REPO_ROOT)}/")
    loaded = ", ".join(f"{t}={len(defs.get(t, []))}" for t in CONTENT_TYPES if defs.get(t))
    print(f"  loaded:   {sum(len(v) for v in defs.values())} files ({loaded})")
    print(f"  checked:  {stats['assets']} asset paths, {stats['references']} references, {stats['types']} type usages")
    print()

    by_cat: dict[str, list[Issue]] = defaultdict(list)
    for issue in report.issues:
        if issue.severity == NOTE and not show_notes:
            continue
        by_cat[issue.category].append(issue)

    for cat in CATEGORY_ORDER:
        issues = by_cat.get(cat, [])
        e = sum(1 for i in issues if i.severity == ERROR)
        w = sum(1 for i in issues if i.severity == WARNING)
        n = sum(1 for i in issues if i.severity == NOTE)
        status = c("32", "OK") if not issues else ", ".join(
            x for x in [f"{e} error(s)" if e else "", f"{w} warning(s)" if w else "", f"{n} note(s)" if n else ""] if x)
        print(c("1", f"== {CATEGORY_TITLES[cat]} ") + f"[{status}]")
        order = {ERROR: 0, WARNING: 1, NOTE: 2}
        for issue in sorted(issues, key=lambda i: (order[i.severity], i.file, i.message)):
            tag = c(sev_color[issue.severity], f"{issue.severity:<7}")
            print(f"  {tag} {issue.file}: {issue.message}")
        print()

    errors, warnings, notes = report.count(ERROR), report.count(WARNING), report.count(NOTE)
    print(c("1", "Summary: ") + f"{errors} error(s), {warnings} warning(s), {notes} note(s)")


def main() -> int:
    parser = argparse.ArgumentParser(description="Validate JSON content under data/.")
    parser.add_argument("--warnings-as-errors", action="store_true", help="exit non-zero on warnings too")
    parser.add_argument("--no-notes", action="store_true", help="hide NOTE-level messages")
    parser.add_argument("--color", choices=["auto", "always", "never"], default="auto")
    args = parser.parse_args()

    if not DATA_DIR.is_dir():
        print(f"ERROR: data directory not found: {DATA_DIR}", file=sys.stderr)
        return 2

    use_color = args.color == "always" or (args.color == "auto" and sys.stdout.isatty())
    report = Report()
    known = load_known_types()
    schemas = load_schemas(report)
    defs = load_definitions(report, schemas)
    index = check_ids(report, defs)
    stats = {"assets": check_assets(report, defs)}
    stats["references"], referenced_skills = check_references(report, defs, index)
    stats["types"] = check_types(report, defs, known)
    stats["types"] += check_trigger_schema(report, schemas, known)
    stats["types"] += check_charge_statuses(report, index)
    stats["references"] += check_hero_pools(report, index)
    stats["references"] += check_imps(report, defs, index)
    stats["references"] += check_boss_notices(report, defs)
    check_unreferenced(report, index, referenced_skills)

    print_report(report, defs, stats, show_notes=not args.no_notes, use_color=use_color)

    if report.count(ERROR) or (args.warnings_as_errors and report.count(WARNING)):
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
