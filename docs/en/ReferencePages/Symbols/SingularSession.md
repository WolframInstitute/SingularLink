---
Template: Symbol
Name: SingularSession
Context: WolframInstitute`SingularLink`
Paclet: WolframInstitute/SingularLink
URI: WolframInstitute/SingularLink/ref/SingularSession
RelatedGuides: [SingularLink]
RelatedTutorials: [PolynomialIdeals]
SeeAlso: [StartSingularSession, SingularObject]
---

## Usage

<code>[SingularSession]()[*id*]</code> represents the interpreter opened by StartSingularSession.

## Details & Options

- Read "Status", "Version", "Executable" and "TimeConstraint" by name. A session can be Ready, Busy, Stopped or Closed. DeleteObject releases its retained values and closes its process.

## Basic Examples

```wl
session = StartSingularSession[];
session["Status"]

```

```wl
DeleteObject[session];
```
