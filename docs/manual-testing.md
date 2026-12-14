# Testing SingularLink by hand

Install the platform paclet in a fresh Wolfram kernel as shown in the [README](../README.md). The [polynomial ideals tutorial](en/Tutorials/PolynomialIdeals.md) also builds into an evaluated Documentation Center notebook.

## Reconstruct an ideal from its primary components

```wolfram
Needs["WolframInstitute`SingularLink`"]
s = StartSingularSession[];
r = SingularPolynomialRing[s, 0, {"x", "y"}];
i = SingularEvaluate[s, "ideal(y-x^2,y-1)"];
SingularLoadLibrary[s, "primdec.lib"];
parts = SingularCall[s, "primdecGTZ", i];
SingularCall[s, "size", parts]
```

Expect two components. The two points are (1, 1) and (−1, 1). Inspect the primary ideals, then compare their intersection to the input with exact reductions.

```wolfram
left = SingularPart[parts, 1, 1];
right = SingularPart[parts, 2, 1];
{left["String"], right["String"]}
intersection = SingularCall[s, "intersect", left, right];
SingularExecute[s, "proc sameIdeal(ideal a, ideal b){return(size(reduce(a,std(b)))==0 && size(reduce(b,std(a)))==0);}"];
SingularCall[s, "sameIdeal", intersection, i]
```

The last result is `1`. Repeat with `ideal(x^2,x*y)` to exercise multiplicity. Its primary ideals also intersect to the input, and one primary ideal differs from its associated prime.

To compare independently at a Singular prompt, enter the following.

```singular
LIB "primdec.lib";
ring r = 0,(x,y),dp;
ideal i = y-x^2,y-1;
list parts = primdecGTZ(i);
ideal j = intersect(parts[1][1],parts[2][1]);
size(parts);
size(reduce(i,std(j))) == 0 && size(reduce(j,std(i))) == 0;
```

## Change rings and recover from an error

```wolfram
field = SingularPolynomialRing[s, 7, {"x", "y"}];
p = SingularPolynomial[s, {{2, 0} -> 10, {0, 1} -> -1}];
SingularPolynomialRules[p]
SingularCall[s, "size", left]
SingularSetRing[left];
SingularCall[s, "size", left]
```

The coefficient rules contain 3 and 6. Accessing the old ideal in the prime field returns a `SingularRingMismatch` failure. Selecting its ring makes the same call work.

```wolfram
SingularEvaluate[s, "undefinedName+1"]
SingularEvaluate[s, "6*7"]
DeleteObject[s];
```

The failure contains Singular's diagnostic. The next calculation returns 42.

## Distribution and repeatability

`make all` builds the notebooks and archive and runs the offline and live suites again from a fresh installed copy. The archive checker starts a separate kernel with a disposable paclet base and verifies its path before installation.

The live suites cover exact rational and finite-field polynomials, Gröbner bases, primary components, ideal operations, factorization, quotient rings, explicit maps, singularity invariants, syzygies, resolutions, integer and polynomial matrices, and a noncommutative Weyl algebra. Transport and lifecycle cases exercise real interpreter exits, aborts, timeouts, language errors, malformed replies, repeated handles, paths with spaces and Unicode output across pipe reads.

On December 8, 2026 the source suites ran with Wolfram 15.0 on Apple silicon. The two native interpreters were Singular 4.4.1p5 on macOS and Ubuntu 22.04's 4.2.1 package in an ARM64 container. The latter used the macOS Wolfram kernel and the Linux Singular process. A separate run used a temporary directory whose name included a space, an apostrophe and a Greek letter.

The archive was also exercised interactively. The two components printed as `x-1,y-1` and `x+1,y-1`. Intersection equality returned 1 for both the reduced and nonreduced examples. The same session returned 42 after a native error. For large integer powers in raw source, use `bigint(2)^160`. An ordinary `2^160` uses Singular's fixed-width integer arithmetic and emits an overflow warning.

The consumer suite also compares 48 seeded polynomial products to Wolfram coefficient rules over the rationals and two prime fields. It checks the first term against Singular's own leading exponent in global and local orders. Wire tests cover LF and CRLF writers and data ending in carriage returns.

Use `make benchmark` for startup, scalar round trips, a 100 KB string, sparse polynomials and dense integer matrices. Each timed sample checks its result. The CI log records the native version, kernel platform, sample count, median and 95th percentile. Hosted matrix jobs exercise the packaged bridge on each runner. [CI and release checks](workflows.md)

For 0.1.2, fresh installs passed all 169 Wolfram tests on macOS ARM64, macOS x86-64 under Rosetta and Linux x86-64. The Linux ARM64 build passed the 145 live Wolfram tests through a macOS kernel connected to the Linux interpreter. All four packaged runtimes passed the native library inventory. Upgrading the published 0.1.1 Apple silicon paclet preserved selection of the bundled executable. The Windows CI job runs the same inventory against the packaged Windows interpreter. [Platform checks](../.github/workflows/ci.yml)

## Check all bundled libraries

Run the following on the platform for which the paclet was built. The test extracts the native program into a temporary location, checks structured replies, and starts a fresh process for each of the 221 libraries. It checks diagnostics on both output streams. For the repaired compiled modules it also runs a cone, logarithmic derivation, or multidegree calculation.

```sh
python3 scripts/test-native.py --archive build/WolframInstitute__SingularLink-MacOSX-ARM64-0.1.2.paclet
```

The `Areas` suite checks mathematical results across the fifteen library chapters, PLURAL/D-modules and the free associative algebra. Examples include rectangular rank, invariants of a sign action, normalization of a cusp, real root counts, a binary syndrome, a polynomial matrix kernel, tropical weight ties and a Bernstein–Sato polynomial. The separate load inventory identifies the three libraries with external requirements. Loading a library alone does not exercise every procedure. [Area tests](../SingularLink/Tests/Integration/Areas.wlt) · [Bundled components](bundling.md)

To compare the bundled executable against Singular's own expected output, run its regression driver from the `Tst` directory of the matching source tag. These examples cover primary decomposition, differential operators and a free associative algebra. The driver uses Perl and `uudecode`. [Upstream test instructions](https://github.com/Singular/Singular/blob/Release-4-4-1p5/Tst/README)

```sh
perl regress.cmd -s /absolute/path/to/bin/Singular \
  Short/primdec2.tst Plural/dmod.lst Letterplace/example.tst
```

The 0.1.2 candidate was compared with 85 upstream reference cases for decompositions, standard bases, coefficient rings, differential operators and free algebras. Seventy-nine transcripts matched, including the degree-11 braid in `Letterplace/gb_braidXY.tst`. Of the other six, one printed extra Gröbner basis progress, and four printed a different spelling for the same integer modulus. In `New/qring_ntom.tst`, Singular described the quotient coefficients modulo five as a non-field. The computed basis and reductions matched the reference. An independent check through the link verified division by two, rejection of division by five, and reduction of the defining relations. Use a ring's structured coefficient descriptor when designing a conversion.

## Compute a toric ideal with the bundled interpreter

The map sending a, b and c to s², st and t² has the single relation b² − ac. Compute its kernel by taking the preimage of the zero ideal.

```wolfram
Needs["WolframInstitute`SingularLink`"]
s = StartSingularSession[];
SingularExecute[s, "
  ring source = 0,(a,b,c),lp;
  ring target = 0,(s,t),dp;
  map phi = source,s^2,s*t,t^2;
  ideal zero;
  setring source;
"];
i = SingularEvaluate[s, "preimage(target,phi,zero)"];
SingularPolynomialRules[SingularPart[i,1]]
DeleteObject[s];
```

For this order the coefficient rules are `{{1,0,1} -> -1, {0,2,0} -> 1}`. This example uses the interpreter's map operation and works on a clean installation.
