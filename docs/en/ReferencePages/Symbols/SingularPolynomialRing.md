---
Template: Symbol
Name: SingularPolynomialRing
Context: WolframInstitute`SingularLink`
Paclet: WolframInstitute/SingularLink
URI: WolframInstitute/SingularLink/ref/SingularPolynomialRing
RelatedGuides: [SingularLink]
RelatedTutorials: [PolynomialIdeals]
SeeAlso: [SingularSetRing, SingularPolynomial]
---

## Usage

<code>[SingularPolynomialRing]()[*session*, *characteristic*, *names*, *order*]</code> creates and activates a polynomial ring.

## Details & Options

- Use 0 for the rational field or a prime up to 2147483647 for a prime field. Names are distinct Singular identifiers. The order defaults to dp (degree reverse lexicographic). Use lp for lexicographic order. Extensions, weighted orders, quotient rings and noncommutative algebras can be declared with SingularExecute.

| | | |
| --- | --- | --- |
| TimeConstraint | Automatic | seconds allowed for this request, inherited from the session by default |

## Basic Examples

```wl
session = StartSingularSession[];
ring = SingularPolynomialRing[session,7,{"x","y"},"lp"];
SingularEvaluate[session,"charstr(basering)"]

```

```wl
DeleteObject[session];
```
