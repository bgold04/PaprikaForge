"""Command-line interface for PaprikaForge.

This first CLI supports recipe creation from a JSON file plus a Paprika
template and optional photo.

Example:

python -m paprikaforge.paprika_cli \
  --template examples/template.paprikarecipes \
  --recipe-json examples/recipe.json \
  --photo examples/photo.jpg \
  --output out.paprikarecipes
"""

from __future__ import annotations

import argparse
import json
from pathlib import Path

from paprikaforge.paprika_reader import load_recipe
from paprikaforge.paprika_writer import save_recipe
from paprikaforge.recipe import Recipe


def recipe_from_json(path: str | Path) -> Recipe:
    """Load a neutral Recipe object from JSON."""
    with open(path, "r", encoding="utf-8") as f:
        data = json.load(f)

    return Recipe(
        name=data.get("name", ""),
        ingredients=data.get("ingredients", ""),
        directions=data.get("directions", ""),
        notes=data.get("notes", ""),
        description=data.get("description", ""),
        source=data.get("source", ""),
        source_url=data.get("source_url", ""),
        servings=data.get("servings", ""),
        prep_time=data.get("prep_time", ""),
        cook_time=data.get("cook_time", ""),
        total_time=data.get("total_time", ""),
        categories=list(data.get("categories", []) or []),
        rating=int(data.get("rating", 0) or 0),
        difficulty=data.get("difficulty", ""),
        nutritional_info=data.get("nutritional_info", ""),
    )


def main() -> None:
    parser = argparse.ArgumentParser(
        prog="paprikaforge",
        description="Create and inspect native Paprika .paprikarecipes files.",
    )

    sub = parser.add_subparsers(dest="command", required=True)

    inspect_p = sub.add_parser("inspect", help="Print basic fields from a Paprika file.")
    inspect_p.add_argument("paprika_file")

    create_p = sub.add_parser("create", help="Create a Paprika file from JSON.")
    create_p.add_argument("--template", required=True)
    create_p.add_argument("--recipe-json", required=True)
    create_p.add_argument("--photo")
    create_p.add_argument("--output", required=True)

    args = parser.parse_args()

    if args.command == "inspect":
        recipe = load_recipe(args.paprika_file)
        print(f"Name: {recipe.name}")
        print(f"Servings: {recipe.servings}")
        print(f"Source: {recipe.source}")
        print()
        print("Ingredients:")
        print(recipe.ingredients)
        print()
        print("Directions:")
        print(recipe.directions)
        return

    if args.command == "create":
        recipe = recipe_from_json(args.recipe_json)
        output = save_recipe(
            recipe=recipe,
            template_path=args.template,
            output_path=args.output,
            photo_path=args.photo,
        )
        print(output)
        return


if __name__ == "__main__":
    main()
