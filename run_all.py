"""Rebuild the data, exhibits and paper from the repository root."""

import subprocess
import sys

import typst


if __name__ == "__main__":
    for script in ["code/build_sample.py", "code/analyze_auctions.py"]:
        subprocess.run([sys.executable, script], check=True)
    # Use the compiler's bundled fonts, so layout does not depend on system fonts.
    typst.compile("paper/paper.typ", output="paper/paper.pdf", root=".",
                  ignore_system_fonts=True)
