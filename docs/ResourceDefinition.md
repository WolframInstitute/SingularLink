---
Template: Paclet
ResourceType: Paclet
Name: WolframInstitute/SingularLink
Context: WolframInstitute`SingularLink`
Paclet: WolframInstitute/SingularLink
Description: Compute with Singular polynomials, ideals and libraries from Wolfram Language
ContributedBy: Wolfram Institute
Keywords: [Singular, polynomial ideals, algebra, Groebner bases]
MainGuide: Documentation/English/Guides/SingularLink.nb
License: GPL-2.0-or-later
WolframVersion: 15.0+
Categories: [Algebra]
---

## Details & Options

- Install Singular separately and start an interpreter with [StartSingularSession]().
- A session owns the native ring and its retained objects. Close it with [DeleteObject]().
- Transfer exact polynomial data with [SingularPolynomial]() and [SingularPolynomialRules]().

## Basic Examples

Compute the dimension of a plane curve:

```wl
WithCleanup[
  session = StartSingularSession[],
  SingularPolynomialRing[session, 0, {"x", "y"}];
  SingularEvaluate[session, "dim(std(ideal(y^2-x^3)))"],
  DeleteObject[session]
]
```
