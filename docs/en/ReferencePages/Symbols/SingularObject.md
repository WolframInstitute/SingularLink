---
Template: Symbol
Name: SingularObject
Context: WolframInstitute`SingularLink`
Paclet: WolframInstitute/SingularLink
URI: WolframInstitute/SingularLink/ref/SingularObject
RelatedGuides: [SingularLink]
RelatedTutorials: [PolynomialIdeals]
SeeAlso: [SingularSession, SingularPart, SingularSetRing]
---

## Usage

<code>[SingularObject]()[*sessionID*, *name*]</code> represents a value held by a Singular session.

## Details & Options

- The "Session", "Type" and "String" properties describe a value. Normal requests a lossless copy. Use SingularPolynomialRules for sparse polynomials. DeleteObject releases the native value, including when its ring is inactive.

## Basic Examples

```wl
session = StartSingularSession[];
value = SingularEvaluate[session,"list(1,2,3)"];
value["Type"]

```

```wl
DeleteObject[session];
```
