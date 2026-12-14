(* A client needs only the exported context. Model an exact WL polynomial computation
   that keeps its intermediate values in Singular. *)
clientSession = StartSingularSession[];
SingularExecute[clientSession, "proc clientProduct(poly p,poly q){return(p*q);}"];

checkProducts[characteristic_, order_] := BlockRandom[Module[
	{variables = {cx,cy,cz}, ring, makeRules, asExpression, reference, cases},
	SeedRandom[8714601];
	ring = SingularPolynomialRing[clientSession, characteristic, {"x","y","z"}, order];
	makeRules[] := Table[RandomInteger[{0,4},3] -> RandomInteger[{-18,18}]/RandomChoice[{1,3,5}], 10];
	asExpression[rules_] := Total[(Last[#] Times @@ (variables^First[#]))& /@ rules];
	reference[expr_] := Sort[CoefficientRules[If[characteristic == 0, Expand[expr], PolynomialMod[expr,characteristic]],variables]];
	WithCleanup[
		cases = Table[Module[{a=makeRules[], b=makeRules[], left, right, product, exported},
			WithCleanup[
				left = SingularPolynomial[clientSession,a];
				right = SingularPolynomial[clientSession,b];
				product = SingularCall[clientSession,"clientProduct",left,right];
				exported = SingularPolynomialRules[product];
				Sort[exported] === reference[asExpression[a] asExpression[b]] &&
					(exported === {} || First[First[exported]] === SingularCall[clientSession,"leadexp",product]),
				Scan[DeleteObject, Cases[{product,right,left},_SingularObject]]]
		], 12];
		AllTrue[cases, TrueQ], DeleteObject[ring]]
]];
VerificationTest[checkProducts[0,"dp"],True,TestID->"consumer-random-exact-rational-products"]
VerificationTest[checkProducts[0,"ls"],True,TestID->"consumer-random-local-lex-products"]
VerificationTest[checkProducts[7,"ds"],True,TestID->"consumer-random-local-prime-products"]
VerificationTest[checkProducts[101,"lp"],True,TestID->"consumer-random-lex-prime-products"]

VerificationTest[And @@ Flatten[Table[
	Module[{ring, data, p, expected},
		ring = SingularPolynomialRing[clientSession,0,{"x"},order];
		data = Table[{k} -> (-1)^k/(k+1),{k,0,n-1}];
		expected = If[order === "lp",Reverse[data],data];
		WithCleanup[p = SingularPolynomial[clientSession,data],
			SingularPolynomialRules[p] === expected && SingularCall[clientSession,"size",p] === n,
			DeleteObject[p]; DeleteObject[ring]]],
	{order,{"lp","ls"}},{n,{255,256,257,800}}]], True, TestID -> "large-exports-preserve-coefficients-order-and-native-input"]

VerificationTest[{
	SingularCall[clientSession,"size",{}],
	SingularCall[clientSession,"size",{{}}],
	SingularCall[clientSession,"size",{},{"Output" -> "Capture"}]["Result"],
	SingularCall[clientSession,"size",SingularPart[SingularCall[clientSession,"list",4,{}],2]]
}, {0,1,0,0}, TestID -> "empty-lists-are-positional-arguments"]

VerificationTest[Module[{scalar, polynomial},
	SingularExecute[clientSession, "ring integerCoefficients=integer,(x),dp;"];
	scalar = SingularCall[clientSession,"number",3/2];
	polynomial = SingularPolynomial[clientSession,{{1} -> -3/2}];
	{FailureQ[scalar], FailureQ[polynomial], SingularEvaluate[clientSession,"x+x==2*x"]}
], {True,True,1}, TestID -> "rational-input-never-truncates-to-an-integer"]

VerificationTest[Module[{unit, expected, nonunit},
	SingularExecute[clientSession, "ring residueCoefficients=(integer,8),(x),dp;"];
	unit = SingularPolynomial[clientSession,{{2} -> (2^83+1)/5,{1} -> -1/3,{0} -> 1/3}];
	expected = SingularEvaluate[clientSession,"5*x^2+5*x+3"];
	WithCleanup[
		nonunit = SingularPolynomial[clientSession,{{1} -> 1/3,{0} -> 1/2}];
		{FailureQ[nonunit], MatchQ[unit,_SingularObject] && unit["String"] === expected["String"]},
		DeleteObject[unit]; DeleteObject[expected]]
], {True,True}, TestID -> "fractions-require-invertible-residue-denominators"]

VerificationTest[
	AllTrue[{"\\\n","\\\\\n","\\\r\n","\\\r","a\\\nb","end\r","end\r\n",FromCharacterCode[{955,92,10,128515}]},
		SingularCall[clientSession,"string",#] === # &],
	True,TestID->"literal-backslashes-at-physical-line-end"]
VerificationTest[Module[{r,failed},
	r=SingularPolynomialRing[clientSession,7,{"x","y"}];
	failed=SingularPolynomialRing[clientSession,NextPrime[2^64],{"x","y"}];
	{FailureQ[failed], SingularEvaluate[clientSession,"char(basering)"],DeleteObject[r]}],
	{True,7,Null},TestID->"unsupported-large-characteristic-preserves-ring"]
VerificationTest[Module[{mat,big=10^120+19},
	SingularExecute[clientSession,"bigintmat clientMatrix[2][3]=0,-1," <> IntegerString[big] <> ",7,-" <> IntegerString[big] <> ",8;"];
	mat=SingularEvaluate[clientSession,"clientMatrix"];
	mat === {{0,-1,big},{7,-big,8}}],
	True,TestID->"rectangular-bigint-matrix-mixed-signs"]
VerificationTest[Module[{results,data},
	SingularPolynomialRing[clientSession,0,{"x","y"},"ds"];
	data=SingularPolynomial[clientSession,{{2,0}->4,{0,0}->1,{0,1}->-2}];
	results=SingularPolynomialRules[data]; DeleteObject[data]; results],
	{{0,0}->1,{0,1}->-2,{2,0}->4},TestID->"local-order-preserves-native-leading-term"]

VerificationTest[DeleteObject[clientSession],Null,TestID->"close-downstream-session"]
