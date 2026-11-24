"""Rebuild the analytical outputs from the repository root."""

import subprocess
import sys


if __name__ == "__main__":
    for script in ["code/build_sample.py", "code/analyze_auctions.py"]:
        subprocess.run([sys.executable, script], check=True)
