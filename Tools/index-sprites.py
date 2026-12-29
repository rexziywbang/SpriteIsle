#!/usr/bin/env python3
"""Refresh the path index via GitHub CLI. Reads Git metadata only."""
import json
import re
import subprocess
from collections import defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
REPO = "PokeAPI/sprites"


def api(route):
    return json.loads(subprocess.check_output(["gh", "api", "repos/" + REPO + "/" + route]))


def tree(sha, recursive=False):
    listing = api("git/trees/" + sha + ("?recursive=1" if recursive else ""))
    if listing.get("truncated"):
        raise RuntimeError("Incomplete Git tree for " + sha)
    return listing["tree"]


def child(nodes, name):
    return next(item["sha"] for item in nodes if item["path"] == name)


def paths(nodes, prefix=""):
    for row in nodes:
        path = prefix + row["path"]
        if row["type"] == "blob":
            yield path
        elif row["type"] == "tree":
            if path == "versions":
                yield from paths(tree(row["sha"]), path + "/")
            else:
                for item in tree(row["sha"], recursive=True):
                    if item["type"] == "blob":
                        yield path + "/" + item["path"]


def preference(path):
    # Prefer the original front-facing pixel animations. Keep the base PNG near the
    # front so that devices unable to play a particular file have a cheap fallback.
    parts = path.split("/")
    if path == "versions/generation-v/black-white/animated/#.gif":
        return (0, path)
    if path == "other/showdown/#.gif":
        return (1, path)
    if path == "#.png":
        return (2, path)
    if path == "versions/generation-ix/scarlet-violet/#.webp":
        return (3, path)
    score = 4 if path.endswith(".gif") or "animated" in parts else 6
    score += 8 * ("back" in parts) + 4 * ("female" in parts) + 2 * ("shiny" in parts)
    score += 20 * ("icons" in parts) + 32 * ("#-" in path)
    return (score, path)


def write_index(revision, files):
    by_number = defaultdict(set)
    pattern = re.compile(r"((?:[a-z0-9-]+/)*)([1-9][0-9]*)((?:-[a-z0-9-]+|b)?\.(?:gif|png|webp))")
    for path in files:
        match = pattern.fullmatch(path)
        if match:
            directory, number, suffix = match.groups()
            by_number[int(number)].add(directory + "#" + suffix)
    templates = sorted(set.union(*by_number.values()), key=preference)
    lookup = {template: idx for idx, template in enumerate(templates)}
    entries = {str(n): sorted(lookup[p] for p in paths) for n, paths in sorted(by_number.items())}
    names = (ROOT / "App/Names.csv").read_text().splitlines()
    missing = {line.split(",")[0] for line in names} - entries.keys()
    if missing:
        raise ValueError("Missing sprite IDs " + ", ".join(sorted(missing)))
    payload = dict(revision=revision, templates=templates, entries=entries)
    (ROOT / "App/RemoteIndex.json").write_text(json.dumps(payload, separators=(",", ":")) + "\n")
    print(len(entries), "numbered choices,", sum(map(len, entries.values())), "files")


if __name__ == "__main__":
    commit = api("commits/HEAD")
    root = tree(commit["commit"]["tree"]["sha"])
    sprites = tree(child(root, "sprites"))
    write_index(commit["sha"], paths(tree(child(sprites, "pokemon"))))
