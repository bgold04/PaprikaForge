"""Core recipe model for PaprikaForge.

This module deliberately contains no Paprika-specific archive logic.
It represents a cleaned recipe in a neutral form that can later be exported
to Paprika, Markdown, HTML, JSON, or other recipe systems.
"""

from __future__ import annotations

from dataclasses import dataclass, field
from typing import Optional


@dataclass
class Recipe:
    """Neutral internal recipe representation."""

    name: str = ""
    ingredients: str = ""
    directions: str = ""
    notes: str = ""

    description: str = ""
    source: str = ""
    source_url: str = ""
    servings: str = ""

    prep_time: str = ""
    cook_time: str = ""
    total_time: str = ""

    categories: list[str] = field(default_factory=list)

    rating: int = 0
    difficulty: str = ""
    nutritional_info: str = ""

    photo_bytes: Optional[bytes] = None
    photo_filename: str = ""

    @classmethod
    def from_paprika_json(cls, data: dict) -> "Recipe":
        """Create a Recipe from a Paprika JSON dictionary."""
        return cls(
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
            photo_filename=data.get("photo", ""),
        )

    def apply_to_paprika_json(self, data: dict) -> dict:
        """Apply this Recipe's fields to an existing Paprika JSON dictionary.

        Unknown Paprika fields are intentionally preserved.
        """
        data["name"] = self.name
        data["ingredients"] = self.ingredients
        data["directions"] = self.directions
        data["notes"] = self.notes
        data["description"] = self.description
        data["source"] = self.source
        data["source_url"] = self.source_url
        data["servings"] = self.servings
        data["prep_time"] = self.prep_time
        data["cook_time"] = self.cook_time
        data["total_time"] = self.total_time
        data["categories"] = self.categories
        data["rating"] = self.rating
        data["difficulty"] = self.difficulty
        data["nutritional_info"] = self.nutritional_info
        return data
