---
Template: Symbol
Name: StartSingularSession
Context: WolframInstitute`SingularLink`
Paclet: WolframInstitute/SingularLink
URI: WolframInstitute/SingularLink/ref/StartSingularSession
RelatedGuides: [SingularLink]
RelatedTutorials: [PolynomialIdeals]
SeeAlso: [SingularSession, SingularExecute]
---

## Usage

<code>[StartSingularSession]()[]</code> starts an independent Singular session.

## Details & Options

- A session owns one interpreter. The native version code and resolved executable are available as session properties. The timeout is inherited by requests unless a call overrides it.

| | | |
| --- | --- | --- |
| TimeConstraint | 30 | default maximum seconds per request, or Infinity |
| "Executable" | Automatic | path to the Singular program, otherwise resolved from SINGULARLINK_EXECUTABLE, PATH and standard macOS locations |

## Basic Examples

```wl
session = StartSingularSession[];
session["Version"]

```

```wl
DeleteObject[session];
```
