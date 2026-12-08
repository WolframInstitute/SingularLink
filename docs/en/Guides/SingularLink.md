---
Template: Guide
Name: SingularLink
Title: Computing with Singular
Description: Work with polynomial rings, ideals, modules and Singular libraries from Wolfram Language
Context: WolframInstitute`SingularLink`
Paclet: WolframInstitute/SingularLink
URI: WolframInstitute/SingularLink/guide/SingularLink
Keywords: [Singular, polynomial ideals, computational algebra, primary decomposition]
RelatedTutorials: [PolynomialIdeals]
---

## Abstract

SingularLink connects a Wolfram kernel to a local Singular interpreter. Define a ring, call native algorithms on its ideals and keep intermediate values in that ring.

## Functions

### Sessions and libraries

- `StartSingularSession` opens an interpreter
- `SingularSession` represents the interpreter and reports its status
- `SingularLoadLibrary` loads a Singular library

### Commands and native objects

- `SingularExecute` runs native statements
- `SingularEvaluate` evaluates an expression
- `SingularCall` passes structured Wolfram arguments to native commands
- `SingularObject` retains native values
- `SingularPart` extracts parts of nested values and matrices

### Rings and exact polynomials

- `SingularPolynomialRing` creates and selects a ring
- `SingularSetRing` reactivates a ring
- `SingularPolynomial` imports sparse coefficient rules
- `SingularPolynomialRules` exports exact coefficients and exponent vectors
