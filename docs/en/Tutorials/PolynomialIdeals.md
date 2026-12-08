---
Template: TechNote
Name: PolynomialIdeals
Title: Decomposing a Polynomial Ideal
Description: Find the primary components of an ideal and verify their intersection
Context: WolframInstitute`SingularLink`
Paclet: WolframInstitute/SingularLink
URI: WolframInstitute/SingularLink/tutorial/PolynomialIdeals
Keywords: [primary decomposition, primdecGTZ, ideal intersection]
RelatedGuides: [SingularLink]
---

## Primary components and their intersection

The equations $y=x^2$ and $y=1$ meet at two rational points. Work in the ring of rational polynomials in x and y.

```wl
session = StartSingularSession[];
ring = SingularPolynomialRing[session,0,{"x","y"}];
ideal = SingularEvaluate[session,"ideal(y-x^2,y-1)"];
```

Each entry in the decomposition contains a primary ideal and its associated prime ideal.

```wl
SingularLoadLibrary[session,"primdec.lib"];
components = SingularCall[session,"primdecGTZ",ideal];
SingularCall[session,"size",components]
```

Intersect the two primary components. The order of the components does not affect this test. Both reductions vanish exactly when the ideals coincide.

```wl
first = SingularPart[components,1,1];
second = SingularPart[components,2,1];
intersection = SingularCall[session,"intersect",first,second];
```

```wl
SingularExecute[session,"proc sameIdeal(ideal a, ideal b){return(size(reduce(a,std(b)))==0 && size(reduce(b,std(a)))==0);}"];
SingularCall[session,"sameIdeal",ideal,intersection]
```

Closing the session releases all the intermediate ideals.

```wl
DeleteObject[session];
```
