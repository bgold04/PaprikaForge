# Paprika File Format Notes

These notes are based on reverse engineering Paprika 3 exports.

## Archive structure

A `.paprikarecipes` file is a ZIP archive.

Inside the ZIP archive are one or more files ending in:

`.paprikarecipe`

Each `.paprikarecipe` file is gzip-compressed JSON.

## Current writing strategy

PaprikaForge does not yet synthesize a Paprika recipe from an empty dictionary.

Instead it uses a real Paprika-exported recipe as a compatibility template, then:

1. Preserves unknown metadata.
2. Replaces known recipe fields.
3. Generates a new UUID.
4. Replaces embedded photo data.
5. Recomputes a conservative SHA-256 hash.
6. Writes gzip-compressed JSON inside a ZIP archive.

## Photo observations

Paprika 3 for iPad successfully imported files when photo fields were populated.

A no-photo file generated during early experiments was rejected silently.

Therefore, the current generator should embed a real photo. A neutral placeholder
photo may be used when no actual recipe photo is available.

## Important fields observed

Common fields include:

- name
- ingredients
- directions
- notes
- servings
- source
- source_url
- prep_time
- cook_time
- total_time
- categories
- uid
- created
- hash
- photo
- photo_data
- photo_hash
- photo_large
- photos
- image_url

Unknown fields should be preserved.
