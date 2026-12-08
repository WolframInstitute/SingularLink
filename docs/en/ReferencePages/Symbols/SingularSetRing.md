---
Template: Symbol
Name: SingularSetRing
Context: WolframInstitute`SingularLink`
Paclet: WolframInstitute/SingularLink
URI: WolframInstitute/SingularLink/ref/SingularSetRing
RelatedGuides: [SingularLink]
RelatedTutorials: [PolynomialIdeals]
SeeAlso: [SingularPolynomialRing, SingularObject]
---

## Usage

<code>[SingularSetRing]()[*object*]</code> activates a retained ring or the ring owning a retained object.

## Details & Options

- This explicit operation changes the current ring of the session. A ring-dependent object must be used in its own ring, including when two rings have identical variable names.

| | | |
| --- | --- | --- |
| TimeConstraint | Automatic | seconds allowed for this request, inherited from the session by default |

## Basic Examples

```wl
session = StartSingularSession[];
first = SingularPolynomialRing[session,0,{"x"}];
second = SingularPolynomialRing[session,7,{"x"}];
SingularSetRing[first];
SingularEvaluate[session,"charstr(basering)"]

```

```wl
DeleteObject[session];
```
