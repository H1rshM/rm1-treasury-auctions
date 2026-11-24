"""Rebuild the available RM1 outputs from the repository root."""

import subprocess
import sys


if __name__ == "__main__":
    subprocess.run([sys.executable, "code/build_sample.py"], check=True)
