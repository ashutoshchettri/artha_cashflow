#!/usr/bin/env python3
"""Subset the bundled fonts down to the glyphs Artha actually needs.

The fonts in ``assets/fonts`` ship as full family cuts (GoogleSans alone carries
7525 glyphs), which adds several megabytes to every install for characters the
UI never renders. Shrinking them keeps every font option in Settings while
removing the glyphs that are never drawn.

The character set is the union of:

* every character that appears in ``lib`` and ``test`` (including ``\\uXXXX``
  escapes spelled out in source), and
* a generous fixed margin covering Latin, Latin-1, Latin Extended-A/B,
  combining marks, Devanagari, general punctuation, currency symbols,
  letterlike symbols, arrows, mathematical operators and geometric shapes —
  so user-entered names, currency symbols and punctuation never change shape.

Glyphs outside the subset fall back to the device font at render time, which is
the same behaviour as any character missing from a custom font.

Usage::

    python3 tool/subset_fonts.py            # rewrite assets/fonts in place
    python3 tool/subset_fonts.py --check    # report sizes, write nothing

Requires ``fonttools`` (``pip install fonttools``).
"""

from __future__ import annotations

import argparse
import io
import re
import sys
from pathlib import Path

try:
    from fontTools import subset
except ImportError:  # pragma: no cover - tooling dependency
    sys.exit(
        "fonttools is required: pip install fonttools\n"
        "Run this script from a virtualenv that has it installed."
    )

PROJECT_ROOT = Path(__file__).resolve().parent.parent
FONT_DIR = PROJECT_ROOT / "assets" / "fonts"
SOURCE_DIRS = (PROJECT_ROOT / "lib", PROJECT_ROOT / "test")

# Ranges kept regardless of what the source uses. Ranges the font does not
# actually contain are simply ignored, so it is safe to be generous here.
UNICODE_RANGES: tuple[tuple[int, int], ...] = (
    (0x0020, 0x007E),  # Basic Latin
    (0x00A0, 0x00FF),  # Latin-1 Supplement
    (0x0100, 0x017F),  # Latin Extended-A
    (0x0180, 0x024F),  # Latin Extended-B
    (0x0300, 0x036F),  # Combining Diacritical Marks
    (0x0900, 0x097F),  # Devanagari
    (0x2000, 0x206F),  # General Punctuation
    (0x2070, 0x209F),  # Super/Subscripts
    (0x20A0, 0x20CF),  # Currency Symbols
    (0x2100, 0x214F),  # Letterlike Symbols
    (0x2190, 0x21FF),  # Arrows
    (0x2200, 0x22FF),  # Mathematical Operators
    (0x25A0, 0x25FF),  # Geometric Shapes
    (0xFFFD, 0xFFFD),  # Replacement character
)

ESCAPE_PATTERNS = (
    re.compile(r"\\u\{([0-9a-fA-F]{1,6})\}"),
    re.compile(r"\\u([0-9a-fA-F]{4})"),
    re.compile(r"\\x([0-9a-fA-F]{2})"),
)


def collect_characters() -> set[str]:
    """Every character the app or its tests can put on screen."""
    characters: set[str] = {" "}

    for directory in SOURCE_DIRS:
        for path in sorted(directory.rglob("*.dart")):
            text = path.read_text(encoding="utf-8")

            characters.update(text)

            for pattern in ESCAPE_PATTERNS:
                for match in pattern.finditer(text):
                    code_point = int(match.group(1), 16)
                    if 0 < code_point <= 0x10FFFF:
                        characters.add(chr(code_point))

    for start, end in UNICODE_RANGES:
        characters.update(chr(code_point) for code_point in range(start, end + 1))

    # A lone surrogate cannot be encoded; drop anything unencodable.
    return {character for character in characters if _is_encodable(character)}


def _is_encodable(character: str) -> bool:
    try:
        character.encode("utf-8")
    except UnicodeEncodeError:
        return False
    return True


def subset_font(path: Path, characters: set[str], *, check: bool) -> tuple[int, int]:
    """Subset ``path``.

    Returns ``(bytes before, bytes after)``. The "after" figure is the real
    weight of the subset font; with ``check`` it is measured but never written,
    so the reported saving is an accurate projection of what a real run would
    produce rather than a guess.
    """
    before = path.stat().st_size

    options = subset.Options()
    # Keep every layout feature (kerning, ligatures, contextual alternates) so
    # text renders exactly as it did with the full cut.
    options.layout_features = ["*"]
    options.name_IDs = ["*"]
    options.name_languages = ["*"]
    options.notdef_outline = True
    options.recalc_bounds = True
    options.recalc_timestamp = False
    options.drop_tables = ["DSIG"]

    font = subset.load_font(str(path), options)
    try:
        subsetter = subset.Subsetter(options=options)
        subsetter.populate(text="".join(sorted(characters)))
        subsetter.subset(font)

        buffer = io.BytesIO()
        subset.save_font(font, buffer, options)
    finally:
        font.close()

    # Serialising to the buffer is what makes `--check` able to report a
    # genuine before/after pair; only the write is skipped.
    if check:
        return before, buffer.getbuffer().nbytes

    path.write_bytes(buffer.getvalue())
    return before, path.stat().st_size


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--check",
        action="store_true",
        help="report what a subset would produce without writing anything",
    )
    args = parser.parse_args()

    if args.check:
        print("Dry run: measuring the subset fonts, writing nothing.\n")
    fonts = sorted(FONT_DIR.glob("*.ttf"))
    if not fonts:
        sys.exit(f"No .ttf files found in {FONT_DIR}")

    characters = collect_characters()
    print(f"Character set: {len(characters)} code points")

    total_before = 0
    total_after = 0

    for font in fonts:
        before, after = subset_font(font, characters, check=args.check)
        total_before += before
        total_after += after

        delta = before - after
        percent = (delta / before * 100) if before else 0.0
        print(
            f"{font.name:28s} {before / 1024:8.1f} KB -> {after / 1024:8.1f} KB "
            f"({delta / 1024:+.1f} KB, {percent:+.0f}%)"
        )

    delta = total_before - total_after
    print(
        f"{'TOTAL':28s} {total_before / 1024:8.1f} KB -> "
        f"{total_after / 1024:8.1f} KB ({delta / 1024:+.1f} KB, "
        f"{(delta / total_before * 100) if total_before else 0.0:+.0f}%)"
    )

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
