import os
import tomllib
import unittest
from pathlib import Path

import pyte

from previews import Screen, svg

PALETTE_FILE = Path(__file__).resolve().parents[1] / "catalog/_shared/terminal-palettes.toml"
with Path(os.environ.get("LMX_PREVIEW_PALETTES", PALETTE_FILE)).open("rb") as source:
    PALETTES = tomllib.load(source)


class PreviewColors(unittest.TestCase):
    def test_rose_pine_uses_ansi_palette_for_basic_bright_and_indexed_colors(self) -> None:
        screen = Screen(40, 1, PALETTES["rose-pine"])
        pyte.ByteStream(screen).feed(b"\x1b[34;104mBlue \x1b[38;5;4;48;5;12mIndexed")
        palette = {"foreground": "#e0def4", "background": "#191724"}
        picture = svg(screen, palette, "Rosé Pine", 40, 1)

        self.assertIn('fill="#9ccfd8">Blue</text>', picture)
        self.assertIn('fill="#9ccfd8">Indexed</text>', picture)
        self.assertIn('height="18.0" fill="#9ccfd8"', picture)

    def test_solarized_slot_seven_does_not_replace_equal_explicit_rgb(self) -> None:
        screen = Screen(40, 1, PALETTES["solarized-light"])
        pyte.ByteStream(screen).feed(
            b"\x1b[37;47mANSI \x1b[38;5;7;48;5;7mIndexed \x1b[38;2;192;192;192;48;2;30;40;90mRGB "
            b"\x1b[38;5;196;48;5;244mHigh \x1b[39;49mDefault"
        )
        palette = {"foreground": "#586e75", "background": "#fdf6e3"}
        picture = svg(screen, palette, "Solarized Light", 40, 1)

        self.assertIn('fill="#eee8d5">ANSI</text>', picture)
        self.assertIn('fill="#eee8d5">Indexed</text>', picture)
        self.assertIn('height="18.0" fill="#eee8d5"', picture)
        self.assertIn('fill="#c0c0c0">RGB</text>', picture)
        self.assertIn('height="18.0" fill="#1e285a"', picture)
        self.assertIn('fill="#ff0000">High</text>', picture)
        self.assertIn('height="18.0" fill="#808080"', picture)
        self.assertIn('fill="#586e75">Default</text>', picture)


if __name__ == "__main__":
    unittest.main()
