(* Reuse a warm session for all transfers. Verify every measured result. *)
root = DirectoryName[DirectoryName[$InputFileName]];
PacletDirectoryLoad[FileNameJoin[{root, "SingularLink"}]];
Needs["WolframInstitute`SingularLink`"]

SetAttributes[measure, HoldAll];
measure[label_, repetitions_, body_, expected_] := Module[{samples, result, want = expected},
	If[body =!= want, Print["Incorrect warm-up result for ", label]; Exit[1]];
	samples = Table[With[{elapsed = AbsoluteTiming[result = body;][[1]]},
		If[result =!= want, Print["Incorrect result for ", label]; Exit[1]]; 1000 elapsed], repetitions];
	Print[label, "  n=", repetitions, "  median=", ToString[Round[N@Median[samples], .01]],
		" ms  p95=", ToString[Round[N@Quantile[samples, .95], .01]], " ms"];
];
s = StartSingularSession[];
If[FailureQ[s], Print[s]; Exit[1]];
Print[$SystemID, " / ", $Version, " / Singular ", s["Version"]];
WithCleanup[
	measure["Session start and close", 15, Module[{other = StartSingularSession[]},
		If[FailureQ[other], other, DeleteObject[other]]], Null];
	measure["Scalar round trip", 100, SingularEvaluate[s, "6*7"], 42];
	text = StringRepeat["0123456789", 10000];
	measure["100 KB string echo", 15, SingularCall[s, "string", text], text];
	SingularPolynomialRing[s, 0, {"x","y","z"}];
	Do[
		data = Table[{k,Mod[k,5],1} -> (-1)^k (k+1)/(k+2), {k,n}];
		measure["Import and release " <> IntegerString[n] <> " rational terms", 9,
			Module[{p}, WithCleanup[p = SingularPolynomial[s,data], SingularCall[s,"size",p], DeleteObject[p]]], n];
		value = SingularPolynomial[s,data];
		measure["Export " <> IntegerString[n] <> " rational terms", 9,
			Sort[SingularPolynomialRules[value]], Sort[data]];
		DeleteObject[value], {n,{100,1000}}];
	value = SingularEvaluate[s, "(x+y+z)^170"];
	expectedTerms = Sort[CoefficientRules[Expand[(x+y+z)^170],{x,y,z}]];
	measure["Export 14706 trinomial terms", 5, Sort[SingularPolynomialRules[value]], expectedTerms];
	DeleteObject[value];
	Do[
		matrix = "benchMatrix" <> IntegerString[n];
		SingularExecute[s,"intmat " <> matrix <> "[" <> IntegerString[n] <> "][" <> IntegerString[n] <> "];" <>
			"for(int benchI=1;benchI<=" <> IntegerString[n] <> ";benchI++){" <> matrix <> "[benchI,benchI]=benchI;} kill benchI;"];
		measure["Copy " <> IntegerString[n] <> " x " <> IntegerString[n] <> " integer matrix", 9,
			SingularEvaluate[s, matrix], DiagonalMatrix[Range[n]]], {n,{32,100}}],
	DeleteObject[s]
];
