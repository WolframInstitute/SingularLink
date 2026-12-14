---
Template: Symbol
Name: SingularPolynomialRules
Context: WolframInstitute`SingularLink`
Paclet: WolframInstitute/SingularLink
URI: WolframInstitute/SingularLink/ref/SingularPolynomialRules
RelatedGuides: [SingularLink]
RelatedTutorials: [PolynomialIdeals]
SeeAlso: [SingularPolynomial, SingularPolynomialRing, SingularObject]
---

## Usage

<code>[SingularPolynomialRules]()[*poly*]</code> returns exact sparse coefficient rules in the native monomial order.

## Details & Options

- This conversion supports the rationals and prime fields. Prime-field coefficients are least nonnegative residues. The exponent order is the native ring's variable order. Other coefficient domains can be used through native objects. Nonrepresentable coefficients give a Failure.
- The polynomial must belong to a live session and its ring must be active. Use SingularSetRing to select a retained polynomial's ring. Releasing the polynomial invalidates the handle.

| | | |
| --- | --- | --- |
| TimeConstraint | Automatic | seconds allowed for this request, inherited from the session by default |

## Basic Examples

```wl
session = StartSingularSession[];
ring = SingularPolynomialRing[session,7,{"x","y"}];
p = SingularEvaluate[session,"-x^2+y"];
SingularPolynomialRules[p]

```

```wl
DeleteObject[session];
```
