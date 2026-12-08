"""Exercise the installed Singular process and the bridge, from source or a paclet."""
import argparse
import os
from pathlib import Path
import shutil
import subprocess

from runtime import archived_files, check_layout, executable, host, member
import tempfile
import zipfile


def check_paclet(path, directory):
    system = host()
    root = directory / 'installed package' / 'Resources' / 'Runtime'
    with zipfile.ZipFile(path) as archive:
        for relative, entry in archived_files(archive).items():
            target = root / member(relative)
            target.parent.mkdir(parents=True, exist_ok=True)
            with archive.open(entry) as src, target.open('xb') as dest:
                shutil.copyfileobj(src, dest)
        bridge, = [n for n in archive.namelist() if n.endswith('/Resources/bridge.sing')]
        contents = archive.read(bridge)
    check_layout(root, system)
    program = executable(root, system)
    program.chmod(0o755)
    check(str(program.resolve()), contents, directory)


def literal(path):
    return '"' + path.resolve().as_posix().replace("\\", "\\\\").replace('"', '\\"') + '"'


def check(executable, bridge, directory):
    source = directory / "bridge with spaces.sing"
    source.write_bytes(bridge)
    # Use the same input-file and stdout completion mechanism as the kernel.
    commands = ["option(noloadLib);", "option(noprompt);", f'execute(read("ASCII:r " + {literal(source)}));',
                'print("Native version " + string(system("version")));',
                'ring r=0,(x,y),ds;', 'poly p=x^2+2*y+1;', 'intmat m[2][3]=1,-2,3,0,5,6;']
    expected = {
        "text": b"string\ntext\nleading\ntrailing\n",
        "integer": b"bigint\ninteger\n1267650600228229401496703205376",
        "matrix": b"intmat\nmatrix\n2,3\n1,-2,3,0,5,6",
        "rational": b"number\nrational\n-3/7",
        "order": b"poly\nrules\n0\n0,0:1\n0,1:2\n2,0:1",
        "empty": b"poly\nrules\n0",
        "decomposition": b"int\ninteger\n2",
        "field": b"poly\nrules\n7\n1,0:-1\n0,0:1",
        "finiteFieldTable": b"int\ninteger\n1",
        "extension": b"number\nunavailable\n",
        "integerRing": b"poly\nunavailable\n",
    }
    path = lambda key: literal(directory / (key + ".reply"))
    commands += [
        f'slinkFormat("leading"+slinkNewline+"trailing"+slinkNewline,"Copy",{path("text")});',
        f'slinkFormat(bigint(2)^100,"Copy",{path("integer")});',
        f'slinkFormat(m,"Copy",{path("matrix")});',
        f'slinkFormat(number(-3)/7,"Copy",{path("rational")});',
        f'slinkRules(p,{path("order")});', f'slinkRules(0,{path("empty")});',
        'ring q=0,(x,y),dp;', 'LIB "primdec.lib";', 'ideal i=y-x^2,y-1;',
        'list components=primdecGTZ(i);', 'ideal j=intersect(components[1][1],components[2][1]);',
        'if(size(reduce(i,std(j))) || size(reduce(j,std(i)))){ERROR("incorrect intersection");}',
        f'slinkFormat(size(components),"Copy",{path("decomposition")});',
        'ring f=7,(x,y),dp;', f'slinkRules(1-x,{path("field")});',
        'ring gf=(5^2,a),u,dp;', f'slinkFormat(a^24==1,"Copy",{path("finiteFieldTable")});',
        'ring k=(0,a),u,dp; minpoly=a^2+1;', f'slinkFormat(number(a),"Copy",{path("extension")});',
        'ring z=integer,u,dp;', f'slinkRules(u,{path("integerRing")});',
    ]
    request = directory / "native request.sing"
    request.write_bytes(("\n".join(commands) + '\nprint("SINGULARLINK FINISHED");\n').encode())
    run = subprocess.run([executable, "-t", "--no-rc"], cwd=directory,
                         input=(f'<{literal(request)};\nquit;\n').encode(),
                         capture_output=True, timeout=90)
    stdout = run.stdout.decode("utf-8", "replace")
    stderr = run.stderr.decode("utf-8", "replace")
    if run.returncode or "SINGULARLINK FINISHED" not in stdout or any(
            line.lstrip().startswith("?") for line in (stdout + "\n" + stderr).splitlines()):
        raise RuntimeError(f"Singular exited with {run.returncode}\n{stdout}\n{stderr}")
    for name, content in expected.items():
        reply = (directory / (name + ".reply")).read_bytes().replace(b"\r\n", b"\n")
        if reply != content + b"\n":
            raise ValueError(f"{name}: expected {content!r} plus newline, got {reply!r}")
    version = next(line for line in stdout.splitlines() if line.startswith("Native version "))
    print(f"{version}; {len(expected)} bridge replies and ideal reconstruction passed")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    group = parser.add_mutually_exclusive_group(required=True)
    group.add_argument("--archive", type=Path)
    group.add_argument("--source", type=Path)
    parser.add_argument("--executable", default=os.environ.get("SINGULARLINK_EXECUTABLE") or "Singular")
    arguments = parser.parse_args()
    # On Windows the absolute drive path already contains a colon.
    prefix = "SingularLink QA " if os.name == "nt" else "SingularLink: QA "
    with tempfile.TemporaryDirectory(prefix=prefix) as tmp:
        if arguments.archive:
            check_paclet(arguments.archive, Path(tmp))
        else:
            check(arguments.executable, arguments.source.read_bytes(), Path(tmp))
