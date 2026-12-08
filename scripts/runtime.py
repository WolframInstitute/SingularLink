"""Stage and verify the Singular runtime carried by a platform paclet."""
import argparse
import hashlib
from pathlib import Path, PurePosixPath
import platform
import shutil
import struct
import subprocess
import tarfile
import tempfile
import zipfile

ROOT = Path(__file__).resolve().parents[1]
SYSTEMS = ('Linux-x86-64', 'Linux-ARM64', 'MacOSX-x86-64', 'MacOSX-ARM64', 'Windows-x86-64')
LOCKS = ('runtime-sources.txt', 'cygwin-runtime.txt')


def host():
    os_name = {'Linux': 'Linux', 'Darwin': 'MacOSX', 'Windows': 'Windows'}.get(platform.system())
    arch = {'amd64': 'x86-64', 'x86_64': 'x86-64', 'arm64': 'ARM64', 'aarch64': 'ARM64'}.get(platform.machine().lower())
    system = f'{os_name}-{arch}'
    if system not in SYSTEMS:
        raise ValueError(f'Unsupported host: {platform.system()} {platform.machine()}')
    return system


def executable(root, system):
    return root / 'bin' / ('Singular.exe' if system.startswith('Windows') else 'Singular')


def sha256(file):
    digest = hashlib.sha256()
    for block in iter(lambda: file.read(1024 * 1024), b''):
        digest.update(block)
    return digest.hexdigest()


def fetch_sources(system):
    cache = ROOT / 'build/runtime-sources'
    cache.mkdir(parents=True, exist_ok=True)
    sources = []
    for lock in LOCKS if system.startswith('Windows') else LOCKS[:1]:
        for line in (ROOT / 'scripts' / lock).read_text().splitlines():
            checksum, url = line.split()
            target = cache / url.rsplit('/', 1)[1]
            if not target.is_file():
                with tempfile.TemporaryDirectory(dir=cache) as temporary:
                    download = Path(temporary) / 'download'
                    subprocess.run(['curl', '--fail', '--location', '--silent', '--show-error', '--retry', '3', url, '-o', str(download)], check=True)
                    with download.open('rb') as f:
                        if sha256(f) != checksum:
                            raise ValueError(f'Download checksum mismatch: {url}')
                    download.replace(target)
            with target.open('rb') as f:
                if sha256(f) != checksum:
                    raise ValueError(f'Source checksum mismatch: {target}')
            sources.append(target)
    return sources


def source_kit():
    files = fetch_sources('Windows-x86-64') + [
        ROOT / 'scripts' / name for name in (*LOCKS, 'runtime.py', 'build-runtime.sh', 'COPYING.RUNTIME')
    ]
    files.extend(sorted((ROOT / 'scripts').glob('*.patch')))
    files.append(ROOT / 'docs/bundling.md')
    output = ROOT / 'build/SingularLink-runtime-sources.tar.gz'
    with tarfile.open(output.with_suffix('.part'), 'w:gz', compresslevel=1) as kit:
        for item in files:
            kit.add(item, arcname=item.relative_to(ROOT).as_posix())
    output.with_suffix('.part').replace(output)


def member(name):
    path = PurePosixPath(name)
    if path.is_absolute() or '..' in path.parts or ':' in name or '\\' in name:
        raise ValueError(f'Invalid runtime path: {name}')
    return path


# Keep temporary files and POSIX semaphores writable on shared installations.
WINDOWS_FSTAB = (b'none /tmp usertemp binary,posix=0 0 0\n'
                 b'none /dev/shm usertemp binary,posix=0 0 0\n')


def installed_path(system, name):
    path = member(name)
    # Cygwin mounts the DLL's bin directory at /usr/bin. Singular looks for
    # its data in ../share relative to that mount, including on a clean PC.
    if system.startswith('Windows') and path.parts[:1] == ('share',):
        return PurePosixPath('usr') / path
    return path


def extract(system, destination):
    bundle = ROOT / 'build/runtimes' / system / 'runtime.tar.gz'
    destination.mkdir(parents=True, exist_ok=True)
    if any(destination.iterdir()):
        raise ValueError(f'Expected an empty runtime directory: {destination}')
    with tarfile.open(bundle) as archive:
        for item in archive:
            path = destination / installed_path(system, item.name)
            if item.isdir():
                path.mkdir(parents=True, exist_ok=True)
                continue
            if not item.isfile():
                raise ValueError(f'Unexpected runtime entry: {item.name}')
            path.parent.mkdir(parents=True, exist_ok=True)
            with archive.extractfile(item) as source, path.open('xb') as out:
                shutil.copyfileobj(source, out)
            path.chmod(item.mode & 0o755)
    if system.startswith('Windows'):
        config = destination / 'etc/fstab'
        config.parent.mkdir(exist_ok=True)
        config.write_bytes(WINDOWS_FSTAB)
    check_layout(destination, system)


def check_layout(root, system):
    program = executable(root, system)
    with program.open('rb') as binary:
        header = binary.read(64)
        arm = system.endswith('ARM64')
        if system.startswith('Windows') and header.startswith(b'MZ'):
            binary.seek(struct.unpack_from('<I', header, 60)[0]); ok = binary.read(6) == b'PE\0\0\x64\x86'
        elif system.startswith('Linux') and header.startswith(b'\x7fELF\x02\x01'):
            ok = struct.unpack_from('<H', header, 18)[0] == (183 if arm else 62)
        elif system.startswith('MacOSX') and header.startswith(b'\xcf\xfa\xed\xfe'):
            ok = struct.unpack_from('<I', header, 4)[0] == (0x100000c if arm else 0x1000007)
        else:
            ok = False
    if not ok:
        raise ValueError(f'Wrong executable for {system}: {program}')
    for item in ['share/singular/LIB/primdec.lib', 'share/singular/LIB/standard.lib']:
        if not (root / installed_path(system, item)).is_file():
            raise ValueError(f'Missing runtime file: {item}')
    if not any((root / installed_path(system, 'share/factory/gftables')).glob('*')):
        raise ValueError('Missing finite field tables')
    for item in ['singular-*/COPYING', 'singular-*/GPL2', 'singular-*/GPL3', 'gmp-*/COPYING*', 'mpfr-*/COPYING*', 'flint-*/COPYING*', 'cddlib-*/COPYING*']:
        if not any((root / 'licenses').glob(item)):
            raise ValueError(f'Missing runtime license: {item}')
    if system.startswith('Windows'):
        needed = ('bin/cygwin1.dll', 'bin/cygintl-8.dll', 'bin/cygiconv-2.dll', 'licenses/Cygwin/CYGWIN_LICENSE')
        if not all((root / name).is_file() for name in needed):
            raise ValueError('Missing Cygwin runtime or license')
        if (root / 'etc/fstab').read_bytes() != WINDOWS_FSTAB:
            raise ValueError('Missing Cygwin temporary directory mounts')
    if system.startswith(('Linux', 'Windows')):
        for notice in ('COPYING3', 'COPYING.RUNTIME'):
            if not (root / 'licenses/GCC' / notice).is_file():
                raise ValueError(f'Missing GCC runtime notice: {notice}')


def archived_files(archive):
    prefix, = [name[:-len('PacletInfo.wl')] for name in archive.namelist() if name.count('/') == 1 and name.endswith('/PacletInfo.wl')]
    runtime = prefix + 'Resources/Runtime/'
    return {name[len(runtime):]: name for name in archive.namelist() if name.startswith(runtime) and not name.endswith('/')}


def verify_archive(system, path):
    with zipfile.ZipFile(path) as archive, tarfile.open(ROOT / 'build/runtimes' / system / 'runtime.tar.gz') as original:
        packed = archived_files(archive)
        for item in original:
            if item.isdir():
                continue
            name = installed_path(system, item.name).as_posix()
            with original.extractfile(item) as source, archive.open(packed.pop(name)) as dest:
                if sha256(source) != sha256(dest):
                    raise ValueError(f'Packaged runtime differs: {name}')
        if system.startswith('Windows') and archive.read(packed.pop('etc/fstab')) != WINDOWS_FSTAB:
            raise ValueError('Packaged Cygwin mount table differs')
        if packed:
            raise ValueError(f'Unexpected packaged files: {list(packed)}')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest='action', required=True)
    for name in ('host', 'systems', 'sources'):
        commands.add_parser(name)
    for name in ('fetch', 'extract', 'prepare', 'verify'):
        sub = commands.add_parser(name)
        sub.add_argument('system', choices=SYSTEMS)
        if name != 'fetch':
            sub.add_argument('path', type=Path)
    args = parser.parse_args()
    if args.action == 'host': print(host())
    elif args.action == 'systems': print(' '.join(SYSTEMS))
    elif args.action == 'sources': source_kit()
    elif args.action == 'fetch': fetch_sources(args.system)
    elif args.action == 'extract': extract(args.system, args.path)
    elif args.action == 'prepare':
        with tempfile.TemporaryDirectory(dir=args.path.parent) as tmp:
            fresh = Path(tmp) / 'unpacked'
            extract(args.system, fresh)
            (fresh / '.ready').touch()
            if args.path.is_dir():
                args.path.rename(Path(tmp) / 'previous')
            fresh.rename(args.path)
    elif args.action == 'verify': verify_archive(args.system, args.path)
