"""Read native Paprika `.paprikarecipes` archives.

Paprika observations:

* `.paprikarecipes` is a ZIP archive.
* Each contained `.paprikarecipe` member is gzip-compressed JSON.
* A file may contain one or more recipes.
"""

from __future__ import annotations

import gzip
import json
import zipfile
from pathlib import Path
from typing import Any

from paprikaforge.recipe import Recipe


class PaprikaReadError(RuntimeError):
    """Raised when a Paprika archive cannot be read."""


def read_paprika_jsons(path: str | Path) -> list[dict[str, Any]]:
    """Return all decoded JSON recipe dictionaries from a Paprika archive."""
    archive_path = Path(path)

    if not archive_path.exists():
        raise PaprikaReadError(f"File not found: {archive_path}")

    recipes: list[dict[str, Any]] = []

    try:
        with zipfile.ZipFile(archive_path, "r") as zf:
            members = [
                name for name in zf.namelist()
                if name.endswith(".paprikarecipe")
            ]

            if not members:
                raise PaprikaReadError(
                    f"No .paprikarecipe members found in {archive_path}"
                )

            for member in members:
                compressed = zf.read(member)
                raw_json = gzip.decompress(compressed)
                data = json.loads(raw_json.decode("utf-8"))
                recipes.append(data)

    except zipfile.BadZipFile as exc:
        raise PaprikaReadError(f"Not a valid ZIP archive: {archive_path}") from exc
    except OSError as exc:
        raise PaprikaReadError(f"Could not decompress Paprika member") from exc
    except json.JSONDecodeError as exc:
        raise PaprikaReadError(f"Could not decode Paprika JSON") from exc

    return recipes


def load_recipe(path: str | Path) -> Recipe:
    """Load the first recipe from a `.paprikarecipes` archive."""
    data = read_paprika_jsons(path)[0]
    return Recipe.from_paprika_json(data)


def load_template_json(path: str | Path) -> dict[str, Any]:
    """Load the first raw Paprika JSON dictionary.

    Used as a compatibility-preserving template for writing new recipes.
    """
    return read_paprika_jsons(path)[0]
