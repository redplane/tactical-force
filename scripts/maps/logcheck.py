"""Compile-log and engine-log checks (P5 design section 6.3). Standard library only.

CLI: logcheck.py compile <log>
     logcheck.py engine <log> --map <name> [--client] [--no-world-lights] [--quiet]
Exit: 0 pass, 9 findings with severity error, 2 log missing.
"""
from __future__ import annotations

import argparse
import re
import sys
from dataclasses import dataclass


@dataclass(frozen=True)
class LogFinding:
    severity: str
    line_no: int
    text: str
    rule: str


COMPILE_ERRORS = [r"Fatal Error", r"LEAK in hull", r'Texture ".*" failed to load', r"MAX_MAP_\w+ limit"]
ENGINE_ERRORS = [r"Host_Error", r"Custom renderer disabled", r"Mod_LoadCubemaps: funny lump size",
                 r"GL_RenderCubemap: failed to allocate",
                 r"COM_LoadMaterials: (found|unknown material token|EOF)"]
ENGINE_WARNINGS = [r"couldn't load grassinfo"]
ENGINE_ALLOW = [r"Unable to find tf_\w+\.mip", r"Unable to find (sky|origin|null|clip)\.mip",
                r"SDL: \[Error\] Unknown sensor type"]
WORLD_LIGHTS_REQUIRE = r"\d+ world lights"
ENGINE_REQUIRE = [r'Dll loaded for game "Tactical Force', WORLD_LIGHTS_REQUIRE]
# P15bz.2: the real game is quiet (its client forces developer 0), so its log holds no map-load or world-lights line:
# a quiet log only has to show the game started and hold no error / crash line.
QUIET_REQUIRE = [r"Game started at"]
QUIET_ERRORS = ENGINE_ERRORS + [r"Sys_Error", r"Crash: address", r"Fatal Error"]


def scan(text: str, errors: list, allow: list, severity: str = "error") -> list:
    findings = []
    allow_re = [re.compile(p) for p in allow]
    err_re = [(p, re.compile(p)) for p in errors]
    for no, line in enumerate(text.splitlines(), 1):
        if any(a.search(line) for a in allow_re):
            continue
        for pattern, rx in err_re:
            if rx.search(line):
                findings.append(LogFinding(severity, no, line.strip(), pattern))
                break
    return findings


def _read(path: str) -> str:
    with open(path, "r", encoding="latin-1") as fp:
        return fp.read()


def check_compile(path: str) -> list:
    return scan(_read(path), COMPILE_ERRORS, [])


def check_engine(path: str, map_name: str, client: bool = False, require_world_lights: bool = True,
                 quiet: bool = False) -> list:
    """client=True: the log is from a joining client, so the map is seen in `status`, not in Spawn Server.
    quiet=True: the log of the real game at its quiet level (no map-load / world-lights lines): only errors and a crash fail it."""
    text = _read(path)
    if quiet:
        findings = scan(text, QUIET_ERRORS, ENGINE_ALLOW)
        for pattern in QUIET_REQUIRE:
            if not re.search(pattern, text):
                findings.append(LogFinding("error", 0, "missing required line", pattern))
        return findings
    findings = scan(text, ENGINE_ERRORS, ENGINE_ALLOW)
    findings += scan(text, ENGINE_WARNINGS, ENGINE_ALLOW, "warning")
    for pattern in ENGINE_REQUIRE:
        if not require_world_lights and pattern == WORLD_LIGHTS_REQUIRE:
            continue
        if not re.search(pattern, text):
            findings.append(LogFinding("error", 0, "missing required line", pattern))
    template = r"map:\s+%s\b" if client else r"Spawn Server: %s\b"
    if not re.search(template % re.escape(map_name), text):
        findings.append(LogFinding("error", 0, "map %s was never loaded" % map_name, "map-load"))
    return findings


def main(argv: list) -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("mode", choices=("compile", "engine"))
    ap.add_argument("log")
    ap.add_argument("--map")
    ap.add_argument("--client", action="store_true", help="log of a client that joined a server")
    ap.add_argument("--no-world-lights", action="store_true",
                    help="per-map opt-out of the world-lights requirement (third-party maps without pxrad data)")
    ap.add_argument("--quiet", action="store_true",
                    help="log of the real game at its quiet level (P15bz.2): errors and a crash fail it, no map-load line is required")
    args = ap.parse_args(argv)
    try:
        if args.mode == "compile":
            findings = check_compile(args.log)
        else:
            if not args.map:
                ap.error("--map is required for engine mode")
            findings = check_engine(args.log, args.map, args.client, not args.no_world_lights, args.quiet)
    except OSError as exc:
        print("logcheck: cannot read %s: %s" % (args.log, exc), file=sys.stderr)
        return 2
    errors = 0
    for f in findings:
        print("logcheck: %s: line %d: %s [%s]" % (f.severity, f.line_no, f.text, f.rule))
        errors += f.severity == "error"
    if not errors:
        print("logcheck: %s log OK (%d warnings)" % (args.mode, len(findings)))
    return 9 if errors else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
