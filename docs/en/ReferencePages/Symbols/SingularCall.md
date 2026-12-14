---
Template: Symbol
Name: SingularCall
Context: WolframInstitute`SingularLink`
Paclet: WolframInstitute/SingularLink
URI: WolframInstitute/SingularLink/ref/SingularCall
RelatedGuides: [SingularLink]
RelatedTutorials: [PolynomialIdeals]
SeeAlso: [SingularEvaluate, SingularLoadLibrary, SingularPart]
---

## Usage

<code>[SingularCall]()[*session*, *name*, *args*]</code> calls a native function or loaded library procedure with structured arguments.

## Details & Options

- The name may be qualified as package::procedure. Arguments can be integers, rationals in an active coefficient domain, strings, nested lists and retained objects. A Wolfram list becomes a native list. Use "ReturnType" -> "Void" for procedures called for their side effects.
- An empty list counts as one argument. A rational argument requires an invertible denominator in the active coefficient ring.

| | | |
| --- | --- | --- |
| TimeConstraint | Automatic | seconds allowed for this request, inherited from the session by default |
| "Output" | "Print" | print, discard or capture native output with "Print", "Discard" or "Capture" |
| "ReturnType" | Automatic | native handle ("Object"), lossless Wolfram value ("Copy") or display text ("String"), or "Void" for side effects |

## Basic Examples

```wl
session = StartSingularSession[];
SingularCall[session,"bigint",2^100]

```

```wl
DeleteObject[session];
```
