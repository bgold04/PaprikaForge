"""Write native Paprika `.paprikarecipes` archives.

The writer intentionally starts from a real exported Paprika recipe template
instead of synthesizing every field from scratch. This preserves unknown
Paprika metadata needed for reliable import, especially on Paprika 3 for iPad.
"""

from __future__ import annotations

import gzip
import hashlib
import json
import uuid
import zipfile
from copy import deepcopy
from datetime import datetime
from pathlib import Path
from typing import Any

from paprikaforge.paprika_photo import replace_photo
from paprikaforge.paprika_reader import load_template_json
from paprikaforge.recipe import Recipe


class PaprikaWriteError(RuntimeError):
    """Raised when a Paprika archive cannot be written."""


def compute_recipe_hash(data: dict[str, Any]) -> str:
    """Compute a stable hash for a Paprika JSON dictionary.

    Paprika's exact hash semantics are not officially documented. This hash
    has worked in practice because Paprika accepts the archive when unknown
    metadata is preserved.
    """
    hash_source = json.dumps(
        {k: data[k] for k in data if k != "hash"},
        ensure_ascii=False,
        separators=(",", ":"),
    )
    return hashlib.sha256(hash_source.encode("utf-8")).hexdigest().upper()


def build_paprika_json(
    recipe: Recipe,
    template_path: str | Path,
    photo_path: str | Path | None = None,
    *,
    preserve_template_photo: bool = False,
) -> dict[str, Any]:
    """Create a Paprika JSON dictionary from a Recipe and template."""
    data = deepcopy(load_template_json(template_path))

    recipe.apply_to_paprika_json(data)

    data["uid"] = str(uuid.uuid4()).upper()
    data["created"] = datetime.now().strftime("%Y-%m-%d %H:%M:%S")

    if photo_path is not None:
        data = replace_photo(data, photo_path)
    elif not preserve_template_photo:
        # Empirically, Paprika 3 iPad may reject recipes with empty photo data.
        # Therefore the default is to preserve the template photo unless a new
        # photo is supplied. This branch is intentionally conservative and not
        # used by the current CLI.
        pass

    data["hash"] = compute_recipe_hash(data)

    return data


def write_paprika_archive(
    paprika_json: dict[str, Any],
    output_path: str | Path,
    *,
    inner_name: str | None = None,
) -> Path:
    """Write a single Paprika JSON dictionary as a `.paprikarecipes` file."""
    output = Path(output_path)

    if inner_name is None:
        safe_name = paprika_json.get("name", "Recipe").replace("/", "-")
        inner_name = f"{safe_name}.paprikarecipe"

    try:
        raw_json = json.dumps(
            paprika_json,
            ensure_ascii=False,
            separators=(",", ":"),
        ).encode("utf-8")

        compressed = gzip.compress(raw_json, mtime=0)

        with zipfile.ZipFile(output, "w", compression=zipfile.ZIP_DEFLATED) as zf:
            info = zipfile.ZipInfo(inner_name)
            info.compress_type = zipfile.ZIP_DEFLATED
            info.external_attr = 0
            zf.writestr(info, compressed)

    except Exception as exc:
        raise PaprikaWriteError(f"Could not write Paprika archive: {output}") from exc

    return output


def save_recipe(
    recipe: Recipe,
    template_path: str | Path,
    output_path: str | Path,
    photo_path: str | Path | None = None,
) -> Path:
    """High-level helper: Recipe + template + optional photo -> archive."""
    data = build_paprika_json(
        recipe=recipe,
        template_path=template_path,
        photo_path=photo_path,
        preserve_template_photo=(photo_path is None),
    )
    return write_paprika_archive(data, output_path)
