from dataclasses import dataclass, field
from typing import List, Optional


@dataclass
class Recipe:

    name: str = ""

    description: str = ""

    source: str = ""

    source_url: str = ""

    servings: str = ""

    prep_time: str = ""

    cook_time: str = ""

    total_time: str = ""

    categories: List[str] = field(default_factory=list)

    ingredients: str = ""

    directions: str = ""

    notes: str = ""

    photo: Optional[bytes] = None