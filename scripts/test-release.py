"""Check release provenance and retries in a disposable, entirely local Git repo."""
import importlib.util
import json
from pathlib import Path
import subprocess
import tempfile
import unittest
from types import SimpleNamespace

spec = importlib.util.spec_from_file_location("release", Path(__file__).with_name("release-artifact.py"))
release = importlib.util.module_from_spec(spec)
spec.loader.exec_module(release)


class ReleaseTest(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        release.ROOT = Path(tmp.name)
        release.PACLET = release.ROOT / "SingularLink"
        (release.PACLET / "build").mkdir(parents=True)
        (release.PACLET / "Documentation").mkdir()
        (release.PACLET / "ResourceDefinition.nb").write_bytes(b"definition")
        (release.PACLET / "PacletInfo.wl").write_text('"Version" -> "0.1.0",\n', encoding="utf-8")
        (release.ROOT / "build").mkdir()
        self.archive = "WolframInstitute__SingularLink-0.1.0.paclet"
        (release.ROOT / "build/common").mkdir()
        (release.ROOT / "build/common" / self.archive).write_bytes(b"verified bytes")
        (release.PACLET / "build" / self.archive).write_bytes(b"verified bytes")
        for system in release.SYSTEMS:
            (release.ROOT / "build" / f"WolframInstitute__SingularLink-{system}-0.1.0.paclet").write_bytes(system.encode())
        (release.ROOT / "build/SingularLink-runtime-sources.tar.gz").write_bytes(b"corresponding source")
        release.git("init", "-q", "-b", "main")
        release.git("add", ".")
        self.commit("initial")
        release.git("update-ref", "refs/remotes/origin/main", "HEAD")
        release.git("tag", "v0.1.0")
        self.inputs = SimpleNamespace(action="stage", directory=release.ROOT / "dist", tag=None)
        release.run(self.inputs)
        self.inputs.action = "verify"

    def commit(self, message):
        release.git("-c", "user.name=CI", "-c", "user.email=ci@example.invalid",
                    "commit", "--allow-empty", "-qm", message)

    def test_matching_tag_and_retry(self):
        self.inputs.tag = "v0.1.0"
        release.run(self.inputs)
        release.run(self.inputs)

    def test_wrong_tag_version(self):
        self.inputs.tag = "v1.0.0"
        with self.assertRaisesRegex(ValueError, "release tag"):
            release.run(self.inputs)

    def test_archive_tampering(self):
        (self.inputs.directory / "WolframInstitute__SingularLink-Windows-x86-64-0.1.0.paclet").write_bytes(b"changed")
        with self.assertRaisesRegex(ValueError, "checksum"):
            release.run(self.inputs)

    def test_missing_bundle(self):
        (self.inputs.directory / "pacletpage-build.tar.gz").unlink()
        with self.assertRaises(FileNotFoundError):
            release.run(self.inputs)

    def test_missing_platform_or_source(self):
        assets = [f"WolframInstitute__SingularLink-{system}-0.1.0.paclet" for system in release.SYSTEMS]
        for name in [*assets, "SingularLink-runtime-sources.tar.gz"]:
            with self.subTest(name=name):
                asset = self.inputs.directory / name
                backup = asset.with_suffix(".saved")
                asset.rename(backup)
                try:
                    with self.assertRaises(FileNotFoundError):
                        release.run(self.inputs)
                finally:
                    backup.rename(asset)

    def test_another_build_commit(self):
        manifest = self.inputs.directory / "build.json"
        data = json.loads(manifest.read_text(encoding="utf-8"))
        data["commit"] = "another commit"
        manifest.write_text(json.dumps(data), encoding="utf-8")
        with self.assertRaisesRegex(ValueError, "provenance"):
            release.run(self.inputs)

    def test_different_packaged_bytes(self):
        self.inputs.action = "stage"
        (release.PACLET / "build" / self.archive).write_bytes(b"different")
        with self.assertRaisesRegex(ValueError, "tested paclet"):
            release.run(self.inputs)

    def test_tag_off_main(self):
        self.commit("unmerged")
        release.git("tag", "-f", "v0.1.0")
        self.inputs.tag = "v0.1.0"
        with self.assertRaises(subprocess.CalledProcessError):
            release.run(self.inputs)


if __name__ == "__main__":
    unittest.main()
