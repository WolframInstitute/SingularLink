session=StartSingularSession[];
ring=SingularPolynomialRing[session,0,{"x","y"}];
SingularExecute[session,"proc sameIdeal(ideal a,ideal b){return(size(reduce(a,std(b)))==0 && size(reduce(b,std(a)))==0);}"];
VerificationTest[
	SingularLoadLibrary[session,"primdec.lib"],
	Null, TestID -> "load-upstream-library"]
ide=SingularEvaluate[session,"ideal(y-x^2,y-1)"];
parts=SingularCall[session,"primdecGTZ",ide];
VerificationTest[
	{parts["Type"],SingularCall[session,"size",parts]},
	{"list",2}, TestID -> "primary-decomposition"]
VerificationTest[
	SingularCall[session,"sameIdeal",SingularCall[session,"intersect",SingularPart[parts,1,1],SingularPart[parts,2,1]],ide],
	1, TestID -> "reconstruct-primary-components"]
VerificationTest[
	AllTrue[{1,2},SingularCall[session,"sameIdeal",SingularPart[parts,#,1],SingularPart[parts,#,2]]===1&],
	True, TestID -> "prime-components"]
VerificationTest[
	SingularPart[parts,9][[1]],
	"SingularEvaluationError", TestID -> "invalid-component"]
nonreduced=SingularEvaluate[session,"ideal(x^2,x*y)"];
primary=SingularCall[session,"primdecGTZ",nonreduced];
VerificationTest[
	SingularCall[session,"sameIdeal",SingularCall[session,"intersect",SingularPart[primary,1,1],SingularPart[primary,2,1]],nonreduced],
	1, TestID -> "nonreduced-intersection"]
VerificationTest[
	Sort[Table[SingularCall[session,"sameIdeal",SingularPart[primary,k,1],SingularPart[primary,k,2]],{k,2}]],
	{0,1}, TestID -> "embedded-component"]
VerificationTest[
	SingularCall[session,"sameIdeal",SingularCall[session,"radical",nonreduced],SingularEvaluate[session,"ideal(x)"]],
	1, TestID -> "radical"]
basis=SingularCall[session,"std",ide];
VerificationTest[
	{SingularCall[session,"dim",basis],SingularCall[session,"vdim",basis]},
	{0,2}, TestID -> "dimension-and-length"]
VerificationTest[
	SingularPolynomialRules[SingularCall[session,"reduce",SingularEvaluate[session,"x^2-1"],basis]],
	{}, TestID -> "ideal-membership"]
VerificationTest[
	SingularPolynomialRules[SingularCall[session,"reduce",SingularEvaluate[session,"x"],basis]],
	{{1,0}->1}, TestID -> "nonmembership"]
VerificationTest[
	SingularCall[session,"sameIdeal",SingularCall[session,"eliminate",ide,SingularEvaluate[session,"y"]],SingularEvaluate[session,"ideal(x^2-1)"]],
	1, TestID -> "elimination"]
fact=SingularEvaluate[session,"factorize((x+y)^3*(x-y)^2)"];
VerificationTest[
	Sort[SingularPart[fact,2]],
	{1,2,3}, TestID -> "factor-multiplicities"]
VerificationTest[
	SingularExecute[session,"ideal ci=x^2,y^2; module rel=syz(ci);"],
	Null, TestID -> "syzygy-module"]
VerificationTest[
	SingularEvaluate[session,"matrix(ci)*matrix(rel)==0"],
	1, TestID -> "syzygy-relation"]
resolution=SingularEvaluate[session,"res(ci,0)"];
VerificationTest[
	{resolution["Type"],SingularCall[session,"betti",resolution]},
	{"resolution",{{1,0,0},{0,2,0},{0,0,1}}}, TestID -> "free-resolution-betti"]
VerificationTest[
	SingularEvaluate[session,"hilb(std(ci),1)"],
	{1,0,-2,0,1,0}, TestID -> "hilbert-series"]
SingularExecute[session,"matrix M[2][2]=x,y,y,x;"];
matrix=SingularEvaluate[session,"M"];
VerificationTest[
	SingularPolynomialRules[SingularPart[matrix,{1,2}]],
	{{0,1}->1}, TestID -> "matrix-index"]
VerificationTest[
	SingularPolynomialRules[SingularCall[session,"det",matrix]],
	{{2,0}->1,{0,2}->-1}, TestID -> "determinant"]
VerificationTest[
	SingularExecute[session,"ring S=0,(u,v),dp; qring Q=std(u^2-v);"],
	Null, TestID -> "quotient-ring"]
VerificationTest[
	SingularEvaluate[session,"reduce(u^2-v,std(ideal(0)))==0"],
	1, TestID -> "quotient-relation"]
VerificationTest[
	SingularExecute[session,"ring W=0,(x,y),dp; matrix D[2][2]; D[1,2]=1; def testWeyl=nc_algebra(1,D); setring testWeyl;"],
	Null, TestID -> "plural-ring"]
VerificationTest[
	SingularEvaluate[session,"y*x-x*y==1"],
	1, TestID -> "weyl-commutator"]
VerificationTest[
	SingularSetRing[ring],
	Null, TestID -> "return-from-plural"]
VerificationTest[
	SingularCall[session,"sameIdeal",ide,SingularCall[session,"std",ide]],
	1, TestID -> "original-ideal-after-switch"]
DeleteObject[session];
