---
Template: Symbol
Name: SingularExecute
Context: WolframInstitute`SingularLink`
Paclet: WolframInstitute/SingularLink
URI: WolframInstitute/SingularLink/ref/SingularExecute
RelatedGuides: [SingularLink]
RelatedTutorials: [PolynomialIdeals]
SeeAlso: [SingularEvaluate, SingularLoadLibrary]
---

## Usage

<code>[SingularExecute]()[*session*, *source*]</code> runs native statements in the session.

## Details & Options

- Definitions and ring changes have top-level scope. Printed output can be collected together with standard error. A native language error returns a Failure carrying its diagnostics. Statements already executed may have changed the session.

| | | |
| --- | --- | --- |
| TimeConstraint | Automatic | seconds allowed for this request, inherited from the session by default |
| "Output" | "Print" | print, discard or capture native output with "Print", "Discard" or "Capture" |

## Basic Examples

```wl
session = StartSingularSession[];
SingularExecute[session,"int a=21; print(2*a);","Output" -> "Capture"]

```

```wl
DeleteObject[session];
```
