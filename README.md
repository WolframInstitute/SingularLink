# SingularLink

Use [Singular](https://www.singular.uni-kl.de/) to compute with polynomials and ideals in Wolfram Language 15 or later. Singular comes with the paclet.

## Install

Run this in a notebook to install the version for your computer.

```wolfram
PacletInstall[
  ResourceObject[
    CloudObject["https://www.wolframcloud.com/obj/wolframinstitute/DeployedResources/Paclet/WolframInstitute/SingularLink"]
  ]["PacletFile"],
  "ShowProgress" -> True
]
```

## Try it

Count the six independent monomials left after setting `x² = 0` and `y³ = 0`.

```wolfram
Needs["WolframInstitute`SingularLink`"]

session = StartSingularSession[];
SingularPolynomialRing[session, 0, {"x", "y"}];
SingularEvaluate[session, "vdim(std(ideal(x^2, y^3)))"]
```

The result is `6`. Close the session when you finish.

```wolfram
DeleteObject[session];
```

[Function guide](docs/en/Guides/SingularLink.md) · [Worked example](docs/en/Tutorials/PolynomialIdeals.md)
