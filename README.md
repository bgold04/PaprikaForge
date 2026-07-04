# Paprika Recipe Generator

Author: Bert Gold & OpenAI ChatGPT

Status: Prototype

## Purpose

PaprikaForge is an open-source Python toolkit for reading, modifying, and generating native Paprika Recipe Manager (`.paprikarecipes`) files.

It was created to automate the conversion of photographs, OCR, web recipes, Markdown, and other recipe formats into fully importable Paprika recipes without manual copy-and-paste.

PaprikaForge preserves the internal metadata required by Paprika while allowing recipes, photographs, and other content to be programmatically edited.

---

# Philosophy

The user should be able to

Photo

↓

OCR

↓

Clean recipe

↓

Generate .paprikarecipes

↓

Import into Paprika

without editing.

The user should never have to manually copy ingredients or directions.

---

# Functional Requirements

The program shall

* Read existing `.paprikarecipes` files.
* Decode gzip-compressed JSON.
* Preserve all unknown metadata.
* Replace recipe contents.
* Replace embedded photographs.
* Generate new UUIDs.
* Preserve Paprika compatibility.

---

# Inputs

Supported inputs:

* JPEG
* PNG
* PDF
* TXT
* Markdown
* Existing Paprika recipes
* HTML recipes
* URLs

Future:

* OCR directly from iPhone/iPad photographs.

---

# Outputs

Primary output:

`.paprikarecipes`

Secondary outputs:

* Markdown
* HTML
* JSON
* PDF
* Plain text

---

# Recipe Object

The internal recipe object should be independent of Paprika.

Example

Recipe

Name

Yield

Ingredients

Directions

Notes

Prep Time

Cook Time

Total Time

Categories

Cuisine

Source

Source URL

Nutrition

Photo

Rating

Description

---

# OCR

OCR should

* preserve fractions
* preserve units
* preserve ingredient ordering
* preserve numbered directions

OCR cleanup should correct

Tbsp

Tablespoon

tsp

°F

grams

etc.

---

# Standardization

Optional improvements

* convert cups to grams
* normalize ingredient names
* normalize capitalization
* standardize units
* remove OCR artifacts

Never change the recipe unless requested.

---

# Photographs

Embedded photographs should

* preserve original aspect ratio
* resize appropriately for Paprika
* generate proper hashes
* replace existing embedded photo
* preserve compatibility

---

# Architecture

paprika/

reader.py

writer.py

photo.py

recipe.py

ocr.py

html.py

markdown.py

json.py

---

# Command Line

Examples

paprika-import recipe.jpg

paprika-import recipe.pdf

paprika-import recipe.txt

paprika-import recipe.md

paprika-import recipe.html

paprika-import recipe.paprikarecipes

---

# Future GUI

Drag

↓

Drop

↓

Import into Paprika

---

# Testing

Test against

Paprika 3

Paprika 4

iPad

Mac

Windows

---

# Reverse Engineering Notes

The current implementation was developed by reverse engineering exported Paprika files.

Important observations

* `.paprikarecipes` is a ZIP archive.
* Contains one or more `.paprikarecipe` files.
* `.paprikarecipe` is gzip-compressed JSON.
* Unknown metadata must be preserved.
* Embedded photo metadata affects successful imports.
* Replacing recipe fields while preserving template metadata produces valid imports.

---

# Long-term Goals

Eventually this project should

* OCR directly from recipe photographs
* Import web recipes
* Batch convert folders of recipes
* Standardize recipes
* Compute baker's percentages
* Generate nutrition data
* Generate shopping lists
* Sync with Paprika

---

# License

MIT
