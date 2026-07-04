"""Photo utilities for Paprika recipe JSON.

Paprika imports are sensitive to photo-related metadata. This module keeps
all photo replacement logic in one place.
"""

from __future__ import annotations

import base64
import hashlib
import io
import uuid
from pathlib import Path

from PIL import Image


class PaprikaPhotoError(RuntimeError):
    """Raised when a photo cannot be prepared for Paprika."""


def prepare_jpeg_bytes(
    photo_path: str | Path,
    max_size: tuple[int, int] = (1200, 1200),
    quality: int = 85,
) -> bytes:
    """Open an image, convert to RGB JPEG, resize, and return bytes."""
    path = Path(photo_path)

    if not path.exists():
        raise PaprikaPhotoError(f"Photo not found: {path}")

    try:
        img = Image.open(path).convert("RGB")
        img.thumbnail(max_size)

        buf = io.BytesIO()
        img.save(buf, format="JPEG", quality=quality)
        return buf.getvalue()

    except Exception as exc:
        raise PaprikaPhotoError(f"Could not process photo: {path}") from exc


def replace_photo(
    paprika_json: dict,
    photo_path: str | Path,
    *,
    max_size: tuple[int, int] = (1200, 1200),
    quality: int = 85,
) -> dict:
    """Replace the embedded photo fields in a Paprika JSON dictionary.

    This preserves the surrounding recipe metadata while replacing the actual
    embedded image, its filename, and its hash.
    """
    jpg = prepare_jpeg_bytes(photo_path, max_size=max_size, quality=quality)

    paprika_json["photo"] = f"{uuid.uuid4().upper()}.jpg"
    paprika_json["photo_data"] = base64.b64encode(jpg).decode("ascii")
    paprika_json["photo_hash"] = hashlib.sha256(jpg).hexdigest().upper()

    # These fields exist in exported Paprika recipes. Preserve the keys.
    paprika_json["photo_large"] = None
    paprika_json["photos"] = []

    # Avoid stale remote image references.
    paprika_json["image_url"] = ""

    return paprika_json
