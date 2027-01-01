"""Select a published Agent release and change only its two Formula pins."""

import argparse
import json
from pathlib import Path
import re
import subprocess

FORMULA = Path(__file__).resolve().parents[1] / "Formula/agent.rb"
TAG = r"v(?:0|[1-9][0-9]*)(?:\.(?:0|[1-9][0-9]*)){2}"
SHA = r"[0-9a-f]{40}"
PIN = re.compile(rf'(?m)^      tag:      "({TAG})",\n      revision: "({SHA})"$')


def api(path):
    result = subprocess.check_output(
        ["gh", "api", f"repos/viasnake/agent/{path}"], text=True, timeout=45
    )
    return json.loads(result)


def latest():
    release = api("releases/latest")
    tag = release["tag_name"]
    if (release["draft"] or release["prerelease"] or not release["published_at"]
            or not re.fullmatch(TAG, tag)):
        raise ValueError("Expected a published stable vMAJOR.MINOR.PATCH release")
    # The commits endpoint dereferences annotated as well as lightweight tags.
    sha = api(f"commits/refs/tags/{tag}")["sha"]
    target = release["target_commitish"]
    if re.fullmatch(SHA, target) and target != sha:
        raise ValueError("Release target differs from the published tag")
    return tag, sha


def pins(source):
    [pin] = PIN.findall(source)
    return pin


def version(tag):
    return tuple(map(int, tag[1:].split(".")))


def update(source, tag, sha):
    if not re.fullmatch(TAG, tag) or not re.fullmatch(SHA, sha):
        raise ValueError("Invalid tag or commit SHA")
    old_tag, old_sha = pins(source)
    if version(tag) < version(old_tag):
        raise ValueError("Refusing to downgrade Agent")
    if tag == old_tag and sha != old_sha:
        raise ValueError("Published tag moved")
    return PIN.sub(f'      tag:      "{tag}",\n      revision: "{sha}"', source)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    action = parser.add_mutually_exclusive_group()
    action.add_argument("--apply", nargs=2, metavar=("TAG", "SHA"))
    parser.add_argument("--current", action="store_true")
    action.add_argument("--plan", type=Path, metavar="GITHUB_OUTPUT")
    args = parser.parse_args()
    source = FORMULA.read_text()
    tag, sha = args.apply or (pins(source) if args.current else latest())
    candidate = update(source, tag, sha)
    changed = candidate != source
    print(f"{tag} {sha} ({'update' if changed else 'current'})")
    if args.apply and changed:
        FORMULA.write_text(candidate)
    if args.plan:
        with args.plan.open("a") as out:
            print(f"tag={tag}\nsha={sha}\nchanged={str(changed).lower()}", file=out)


if __name__ == "__main__":
    main()
