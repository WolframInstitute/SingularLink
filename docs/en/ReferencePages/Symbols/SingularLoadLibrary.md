---
Template: Symbol
Name: SingularLoadLibrary
Context: WolframInstitute`SingularLink`
Paclet: WolframInstitute/SingularLink
URI: WolframInstitute/SingularLink/ref/SingularLoadLibrary
RelatedGuides: [SingularLink]
RelatedTutorials: [PolynomialIdeals]
SeeAlso: [SingularCall, SingularExecute]
---

## Usage

<code>[SingularLoadLibrary]()[*session*, *file*]</code> loads a Singular library in the session.

## Details & Options

- An installed library is located on Singular's library path. An explicit path selects a local library. Loading runs trusted Singular code and exposes its public procedures to SingularCall.

| | | |
| --- | --- | --- |
| TimeConstraint | Automatic | seconds allowed for this request, inherited from the session by default |
| "Output" | "Print" | print, discard or capture native output with "Print", "Discard" or "Capture" |

## Basic Examples

```wl
session = StartSingularSession[];
SingularLoadLibrary[session,"primdec.lib"];
SingularEvaluate[session,"defined(primdecGTZ)>0"]

```

```wl
DeleteObject[session];
```
