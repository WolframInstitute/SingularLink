---
Template: Symbol
Name: SingularPolynomial
Context: WolframInstitute`SingularLink`
Paclet: WolframInstitute/SingularLink
URI: WolframInstitute/SingularLink/ref/SingularPolynomial
RelatedGuides: [SingularLink]
RelatedTutorials: [PolynomialIdeals]
SeeAlso: [SingularPolynomialRules, SingularPolynomialRing]
---

## Usage

<code>[SingularPolynomial]()[*session*, *rules*]</code> constructs a polynomial from sparse coefficient rules in the active ring.

## Details & Options

- Each rule maps a vector of nonnegative exponents to an exact integer or rational. Its length matches the number of ring variables. Duplicate powers combine. The empty list gives zero. Denominators must be invertible in the coefficient domain.

| | | |
| --- | --- | --- |
| TimeConstraint | Automatic | seconds allowed for this request, inherited from the session by default |

## Basic Examples

```wl
session = StartSingularSession[];
ring = SingularPolynomialRing[session,0,{"x","y"}];
p = SingularPolynomial[session,{{2,0} -> 1,{0,1} -> -3/2}];
SingularPolynomialRules[p]

```

```wl
DeleteObject[session];
```
