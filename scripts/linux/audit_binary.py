"""Reject Linux release artifacts exceeding the Ubuntu 22.04 ABI contract."""

import json
import re
import subprocess
import sys


def inspect(binary, architecture):
    machines = {"x64": "Advanced Micro Devices X86-64", "arm64": "AArch64"}
    loaders = {"x64": "ld-linux-x86-64.so.2", "arm64": "ld-linux-aarch64.so.1"}
    header = subprocess.check_output(["readelf", "-h", binary], text=True)
    if machines[architecture] not in header:
        raise ValueError(f"Unexpected ELF architecture: {header}")
    dynamic = subprocess.check_output(["readelf", "-d", binary], text=True)
    needed = re.findall(r"Shared library: \[(.*?)\]", dynamic)
    allowed = {
        "libstdc++.so.6", "libgcc_s.so.1", "libc.so.6", "libm.so.6",
        "libdl.so.2", "libpthread.so.0", "librt.so.1", loaders[architecture],
    }
    unexpected = sorted(set(needed) - allowed)
    if unexpected:
        raise ValueError(f"Unbundled native dependencies: {unexpected}")
    symbols = subprocess.check_output(
        ["readelf", "--dyn-syms", "--wide", binary], text=True
    )
    if not re.search(r"\bGLOBAL\s+DEFAULT\s+\d+\s+lt_version$", symbols, re.M):
        raise ValueError("Missing lt_version export")
    versions = subprocess.check_output(["readelf", "--version-info", binary], text=True)
    maxima = {}
    for namespace, ceiling in {
        "GLIBC": (2, 35), "GLIBCXX": (3, 4, 30), "CXXABI": (1, 3, 13)
    }.items():
        found = re.findall(r"Name: " + namespace + r"_([\d.]+)", versions)
        maximum = max((tuple(map(int, value.split("."))) for value in found), default=())
        if maximum > ceiling:
            raise ValueError(f"{namespace}_{'.'.join(map(str, maximum))} exceeds {ceiling}")
        maxima[namespace] = ".".join(map(str, maximum)) if maximum else None
    return {"architecture": architecture, "needed": needed, "max_required_versions": maxima}


if __name__ == "__main__":
    try:
        print(json.dumps(inspect(sys.argv[1], sys.argv[2]), indent=2))
    except (ValueError, subprocess.CalledProcessError) as error:
        sys.exit(str(error))
