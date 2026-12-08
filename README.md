# SingularLink

SingularLink gives Wolfram Language a persistent Singular interpreter for polynomial and ideal computations. Call native commands and installed library procedures, keep intermediate objects in their rings, and copy exact coefficients into Wolfram Language.

## Try it

Use Wolfram Language 15 or later and install Singular. Open a kernel in the repository root and evaluate the following. [Singular downloads](https://www.singular.uni-kl.de/index.php/singular-download.html)

```wolfram
PacletDirectoryLoad[ExpandFileName["SingularLink"]];
Needs["WolframInstitute`SingularLink`"]

session = StartSingularSession[];
ring = SingularPolynomialRing[session, 0, {"x", "y"}];
ideal = SingularEvaluate[session, "ideal(y-x^2,y-1)"];
SingularLoadLibrary[session, "primdec.lib"];
components = SingularCall[session, "primdecGTZ", ideal];
SingularCall[session, "size", components]
```

The result is `2`. Inspect a component while its ring is active, then close the session.

```wolfram
first = SingularPart[components, 1, 1];
first["String"]
DeleteObject[session];
```

For an archive installation use `PacletInstall[File["/path/to/WolframInstitute__SingularLink-0.1.0.paclet"]]`, then evaluate the example starting at `Needs`. Set `SINGULARLINK_EXECUTABLE` or pass `"Executable" -> "/path/to/Singular"` if the interpreter is outside PATH. The dependency is installed separately. Loading SingularLink does not download software.

## Public interface

| Task | Wolfram functions |
| --- | --- |
| Open, inspect and close an interpreter | `StartSingularSession`, `SingularSession`, `DeleteObject` |
| Run native code, call a function or load a library | `SingularExecute`, `SingularEvaluate`, `SingularCall`, `SingularLoadLibrary` |
| Retain results and access their elements | `SingularObject`, `SingularPart`, `Normal` |
| Select rings and transfer sparse polynomials | `SingularPolynomialRing`, `SingularSetRing`, `SingularPolynomial`, `SingularPolynomialRules` |

Raw source and library files are trusted programs. Pass Wolfram data as arguments to `SingularCall`. Exact objects without a Wolfram mapping remain usable through their native handles. [User guide](docs/en/Guides/SingularLink.md) · [Worked decomposition](docs/en/Tutorials/PolynomialIdeals.md) · [Session and value semantics](docs/architecture.md)

## Development

| Command | What it checks |
| --- | --- |
| `make check test` | Source syntax, documented exports and the offline API contract |
| `make test-singular` | Live interpreter, exact conversions, ring ownership and mathematical results |
| `make test-native` | Real interpreter and bridge protocol without a Wolfram kernel |
| `make benchmark` | Median and 95th-percentile latency of verified public API calls |
| `make build` | Evaluated documentation and a local installable archive under `build/` |
| `make check-archive` | Fresh-kernel installation and all packaged suites from the archive |

Run `make deps` to fetch the pinned PacletPage, MarkdownToNotebook and Parser revisions. Subsequent builds reuse those checkouts. Set `SINGULARLINK_DOC_CONVERTER` to test another local converter. [Contributor guide](AGENTS.md) · [Manual checks](docs/manual-testing.md) · [CI, licensing and releases](docs/workflows.md)
