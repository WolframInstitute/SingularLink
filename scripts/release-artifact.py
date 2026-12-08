"""Stage or verify the exact CI build used by a SingularLink release."""
import argparse
import hashlib
import json
from pathlib import Path
import re
import shutil
import subprocess
import tarfile

from runtime import SYSTEMS

ROOT = Path(__file__).resolve().parents[1]
PACLET = ROOT / "SingularLink"


def git(*args):
    return subprocess.check_output(["git", "-C", str(ROOT), *args], text=True).strip()


def digest(path):
    with path.open("rb") as file:
        checksum = hashlib.sha256()
        for chunk in iter(lambda: file.read(1024 * 1024), b""):
            checksum.update(chunk)
        return checksum.hexdigest()


def run(args):
    definition = (PACLET / "PacletInfo.wl").read_text(encoding="utf-8")
    version, = re.findall(r'^\s*"Version"\s*->\s*"(\d+\.\d+\.\d+)"', definition, re.M)
    commit = git("rev-parse", "HEAD")
    info = {"commit": commit, "version": version}
    if args.tag:
        if args.tag != "v" + version or git("rev-parse", f"refs/tags/{args.tag}^{{commit}}") != commit:
            raise ValueError("The release tag must match the paclet version and checked-out commit")
        git("merge-base", "--is-ancestor", commit, "origin/main")

    directory = args.directory
    common = f"WolframInstitute__SingularLink-{version}.paclet"
    archives = [directory / f"WolframInstitute__SingularLink-{system}-{version}.paclet" for system in SYSTEMS]
    sources = directory / 'SingularLink-runtime-sources.tar.gz'
    bundle = directory / "pacletpage-build.tar.gz"
    metadata = directory / "build.json"
    checksums = directory / "SHA256SUMS"
    if args.action == "stage":
        directory.mkdir(parents=True, exist_ok=True)
        for file in [*archives, sources]:
            shutil.copyfile(ROOT / "build" / file.name, file)
        if digest(ROOT / "build/common" / common) != digest(PACLET / "build" / common):
            raise ValueError("The archived PacletPage build differs from the tested paclet")
        with tarfile.open(bundle, "w:gz") as tar:
            def include(member):
                return None if member.name in {"build/cache", "build/incremental"} else member
            for name in ("Documentation", "ResourceDefinition.nb", "build"):
                tar.add(PACLET / name, arcname=name, filter=include)
        metadata.write_text(json.dumps(info, sort_keys=True) + "\n", encoding="utf-8")
    if json.loads(metadata.read_text(encoding="utf-8")) != info:
        raise ValueError("Artifact provenance differs from the release commit or version")
    lines = "".join(f"{digest(file)}  {file.name}\n" for file in (*archives, sources, bundle, metadata))
    if args.action == "stage":
        checksums.write_text(lines, encoding="ascii")
    elif checksums.read_text(encoding="ascii") != lines:
        raise ValueError("Artifact checksum mismatch")
    print(f"Verified {len(archives)} platform paclets and corresponding sources for {commit}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action", choices=("stage", "verify"))
    parser.add_argument("directory", type=Path)
    parser.add_argument("--tag", help="Require an existing release tag on main")
    run(parser.parse_args())
