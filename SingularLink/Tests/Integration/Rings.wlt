session=StartSingularSession[];
ringQ=SingularPolynomialRing[session,0,{"x","y"}];
VerificationTest[
	ringQ["Type"],
	"ring", TestID -> "rational-ring"]
VerificationTest[Module[{value = SingularPolynomial[session,{}]},
	DeleteObject[value];
	{SingularPolynomialRules[value][[1]], SingularPolynomialRules[ringQ][[1]]}],
	{"SingularObjectUnavailable","SingularInvalidPolynomial"}, TestID -> "released-polynomial-and-live-wrong-type"]
VerificationTest[
	SingularEvaluate[session,"ringlist(basering)[1]"],
	0, TestID -> "rational-domain"]
VerificationTest[
	SingularCall[session,"number",-7/9],
	-7/9, TestID -> "exact-rational"]
VerificationTest[
	SingularPolynomialRules[SingularPolynomial[session,{{0,0}->2^30,{0,0}->2^30}]],
	{{0,0}->2^31},TestID->"duplicate-constant-terms-exceed-machine-int"]
polyQ=SingularPolynomial[session,{{0,0}->-2,{2,1}->-3/2,{1,0}->42}];
VerificationTest[
	SingularPolynomialRules[polyQ],
	{{2,1}->-3/2,{1,0}->42,{0,0}->-2}, TestID -> "sparse-rational"]
VerificationTest[
	SingularPolynomialRules[SingularPolynomial[session,{}]],
	{}, TestID -> "zero-polynomial"]
VerificationTest[
	SingularPolynomialRules[SingularPolynomial[session,{{1,1}->3,{1,1}->-3,{0,0}->1}]],
	{{0,0}->1}, TestID -> "powers-cancel"]
VerificationTest[
	SingularPolynomial[session,{{2}->1}][[1]],
	"SingularPolynomialDimension", TestID -> "wrong-arity"]
VerificationTest[
	Normal[polyQ][[1]],
	"SingularConversionUnavailable", TestID -> "no-display-parsing"]
VerificationTest[
	SingularPolynomialRing[session,0,{"x"},"noSuchOrder"][[1]],
	"SingularEvaluationError", TestID -> "invalid-native-order"]
VerificationTest[
	SingularEvaluate[session,"varstr(basering)"],
	"x,y", TestID -> "previous-ring-survives"]
ringF=SingularPolynomialRing[session,7,{"x","y"},"lp"];
polyF=SingularPolynomial[session,{{0,1}->-1,{2,0}->10,{0,0}->1/2}];
VerificationTest[
	SingularPolynomialRules[polyF],
	{{2,0}->3,{0,1}->6,{0,0}->4}, TestID -> "prime-field-residues"]
VerificationTest[
	SingularCall[session,"size",polyQ][[1]],
	"SingularRingMismatch", TestID -> "isomorphic-rings-distinct"]
VerificationTest[
	polyQ["String"][[1]],
	"SingularRingMismatch", TestID -> "wrong-ring-print"]
VerificationTest[
	SingularPolynomial[session,{{0,0}->1/7}][[1]],
	"SingularEvaluationError", TestID -> "noninvertible-denominator"]
VerificationTest[
	With[{value=SingularEvaluate[session,"number(-1)"]},{value["Type"],Normal[value][[1]],value["String"]}],
	{"number","SingularConversionUnavailable","-1"}, TestID -> "prime-field-handle"]
VerificationTest[
	{SingularSetRing[polyQ],SingularEvaluate[session,"char(basering)"]},
	{Null,0}, TestID -> "reactivate-owner"]
VerificationTest[
	{DeleteObject[polyF],SingularEvaluate[session,"char(basering)"]},
	{Null,0}, TestID -> "release-inactive"]
VerificationTest[
	{SingularSetRing[ringF],SingularEvaluate[session,"char(basering)"]},
	{Null,7}, TestID -> "activate-ring"]
VerificationTest[
	SingularSetRing[SingularEvaluate[session,"55","ReturnType"->"Object"]][[1]],
	"SingularObjectHasNoRing", TestID -> "global-object"]
VerificationTest[
	SingularExecute[session,"ring K=(0,alpha),(u),dp; minpoly=alpha^2+1;"],
	Null, TestID -> "algebraic-extension"]
algebraic=SingularEvaluate[session,"number(alpha)"];
VerificationTest[
	{algebraic["Type"],SingularEvaluate[session,"alpha^2+1==0"],Normal[algebraic][[1]]},
	{"number",1,"SingularConversionUnavailable"}, TestID -> "algebraic-number"]
VerificationTest[
	SingularPolynomialRules[SingularEvaluate[session,"alpha*u"]][[1]],
	"SingularConversionUnavailable", TestID -> "unmapped-coefficients"]
VerificationTest[
	SingularExecute[session,"ring Z=integer,(u),dp;"],
	Null, TestID -> "integer-ring"]
VerificationTest[
	SingularEvaluate[session,"number(5)","ReturnType"->"Copy"][[1]],
	"SingularConversionUnavailable", TestID -> "Z-is-not-Q"]
VerificationTest[
	SingularSetRing[ringQ],
	Null, TestID -> "restore-rational-ring"]
VerificationTest[
	Module[{pairs, data, value, product, p, q},
		pairs=Table[{Mod[3k,17],Mod[2k,11]} -> (-1)^k (k+1)/(k+2),{k,0,20}];
		data=FromCoefficientRules[pairs,{p,q}];
		value=SingularPolynomial[session,pairs];
		SingularExecute[session,"proc squareValue(poly a){return(a^2);}"];
		product=SingularCall[session,"squareValue",value];
		Sort[SingularPolynomialRules[product]] === Sort[CoefficientRules[Expand[data^2],{p,q}]]
	],True,TestID->"sparse-product-independent-wolfram-oracle"]
VerificationTest[
	Module[{objects=Table[SingularEvaluate[session,"x+y"],24]},Scan[DeleteObject,Reverse[objects]]; SingularEvaluate[session,"nvars(basering)"]],
	2, TestID -> "many-handles"]
VerificationTest[
	DeleteObject[session],
	Null, TestID -> "close-rings"]
