---
Template: Symbol
Name: SingularPart
Context: WolframInstitute`SingularLink`
Paclet: WolframInstitute/SingularLink
URI: WolframInstitute/SingularLink/ref/SingularPart
RelatedGuides: [SingularLink]
RelatedTutorials: [PolynomialIdeals]
SeeAlso: [SingularObject, SingularEvaluate]
---

## Usage

<code>[SingularPart]()[*object*, *i*, …]</code> extracts one or more successive native parts.

## Details & Options

- Indices start at one. Separate indices descend into nested results. A pair {row, column} selects a matrix element in one step. Indexing returns the same kind of scalar or retained object as SingularEvaluate.

| | | |
| --- | --- | --- |
| TimeConstraint | Automatic | seconds allowed for this request, inherited from the session by default |
| "Output" | "Print" | print, discard or capture native output with "Print", "Discard" or "Capture" |
| "ReturnType" | Automatic | native handle ("Object"), lossless Wolfram value ("Copy") or display text ("String") |

## Basic Examples

```wl
session = StartSingularSession[];
values = SingularEvaluate[session,"list(list(2,3),5)"];
SingularPart[values,1,2]

```

```wl
DeleteObject[session];
```
