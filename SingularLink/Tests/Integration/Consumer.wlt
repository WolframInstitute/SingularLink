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

VerificationTest[
	AllTrue[{"\\\n","\\\\\n","\\\r\n","\\\r","a\\\nb","end\r","end\r\n",FromCharacterCode[{955,92,10,128515}]},
		SingularCall[clientSession,"string",#] === # &],
	True,TestID->"literal-backslashes-at-physical-line-end"]
VerificationTest[Module[{r,failed},
	r=SingularPolynomialRing[clientSession,7,{"x","y"}];
	failed=SingularPolynomialRing[clientSession,NextPrime[2^64],{"x","y"}];
	{FailureQ[failed], SingularEvaluate[clientSession,"charstr(basering)"],DeleteObject[r]}],
	{True,"ZZ/7",Null},TestID->"unsupported-large-characteristic-preserves-ring"]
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
