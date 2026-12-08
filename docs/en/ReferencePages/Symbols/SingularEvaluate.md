---
Template: Symbol
Name: SingularEvaluate
Context: WolframInstitute`SingularLink`
Paclet: WolframInstitute/SingularLink
URI: WolframInstitute/SingularLink/ref/SingularEvaluate
RelatedGuides: [SingularLink]
RelatedTutorials: [PolynomialIdeals]
SeeAlso: [SingularExecute, SingularCall, SingularObject]
---

## Usage

<code>[SingularEvaluate]()[*session*, *source*]</code> evaluates a native expression and returns its value.

## Details & Options

- Automatic copies supported exact scalars and integer arrays. A zero-row integer matrix stays native so its column count is available. Other values without a lossless mapping also stay in the interpreter. Source uses Singular syntax. Only pass trusted source. Use SingularCall to pass Wolfram data.

| | | |
| --- | --- | --- |
| TimeConstraint | Automatic | seconds allowed for this request, inherited from the session by default |
| "Output" | "Print" | print, discard or capture native output with "Print", "Discard" or "Capture" |
| "ReturnType" | Automatic | native handle ("Object"), lossless Wolfram value ("Copy") or display text ("String"), or "Void" for side effects |

## Basic Examples

```wl
session = StartSingularSession[];
SingularEvaluate[session,"2^20"]

```

```wl
DeleteObject[session];
```

## Possible Issues

Singular evaluates powers of ordinary integer literals using its native fixed-width integer arithmetic. Use a bigint operand when the result can exceed that range.

```wl
session = StartSingularSession[];
SingularEvaluate[session,"bigint(2)^160"]
```

```wl
DeleteObject[session];
```
