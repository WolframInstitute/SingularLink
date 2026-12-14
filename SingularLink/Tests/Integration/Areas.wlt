(* Isolate each library's rings, options and exported procedure names. *)
libraryExample[library_, setup_, expression_] := Module[{session = StartSingularSession[], result},
	If[FailureQ[session], Return[session]];
	WithCleanup[
		result = SingularLoadLibrary[session, library, "Output" -> "Discard"];
		If[!FailureQ[result] && setup =!= "", result = SingularExecute[session, setup, "Output" -> "Discard"]];
		If[FailureQ[result], result, SingularEvaluate[session, expression, "Output" -> "Discard"]],
		DeleteObject[session]]
];

rationalPlane = "ring r=0,(x,y),dp;";
VerificationTest[libraryExample["general.lib", "", "binomial(20,6)"], Binomial[20,6],
	TestID -> "general-exact-combinatorics"]
VerificationTest[libraryExample["linalg.lib", rationalPlane <> "matrix A[2][3]=1,2,3,2,4,6;", "mat_rk(A)"],
	1, TestID -> "linear-algebra-rectangular-rank"]
VerificationTest[libraryExample["finvar.lib", rationalPlane <> "matrix M[2][2]=-1,0,0,-1; list G=group_reynolds(M);",
	"size(G)==3 && G[1][1,1]^2==G[1][2,1]^2 && G[1][1,1]==-G[1][2,1]"],
	1, TestID -> "invariant-theory-sign-action"]
VerificationTest[libraryExample["chern.lib", rationalPlane <> "list C=cProj(3);", "size(C)==3 && C[1]==4 && C[2]==6 && C[3]==4"],
	1, TestID -> "chern-classes-projective-three-space"]
VerificationTest[libraryExample["rootsmr.lib", rationalPlane,
	"intvec(nrRootsDeterm(ideal(x^3-x,y^2+1)),nrRootsDeterm(ideal(x^3-x,y^2-1)))"],
	{0,6}, TestID -> "symbolic-real-root-counts"]
VerificationTest[libraryExample["latex.lib", rationalPlane, "texpoly(\"\",x^2+1)"],
	"$x^{2}+1$", TestID -> "visualization-typeset-without-a-viewer"]
VerificationTest[libraryExample["decodegb.lib", "ring r=2,(t),dp; matrix H[1][3]=1,1,1; matrix C[1][3]=1,1,0; matrix E[1][3]=1,0,0; matrix good=syndrome(H,C); matrix bad=syndrome(H,E);",
	"good[1,1]==0 && bad[1,1]==1"], 1, TestID -> "coding-theory-single-error-syndrome"]
VerificationTest[libraryExample["control.lib", rationalPlane <> "matrix A[1][2]=x,y; matrix K=rightKernel(A);",
	"ncols(K)==1 && colrank(K)==1 && A*K==0"], 1, TestID -> "control-polynomial-right-kernel"]
VerificationTest[libraryExample["teachstd.lib", rationalPlane, "spoly(x^2-y,x*y-1)==x-y^2"],
	1, TestID -> "teaching-s-polynomial"]
VerificationTest[libraryExample["tropical.lib", rationalPlane <> "intvec w=1,1;",
	"initialForm(x^2+x*y+y+1,w)==x^2+x*y"], 1, TestID -> "tropical-weight-ties"]
VerificationTest[libraryExample["gfan.lib", "", "dimension(positiveOrthant(3))"],
	3, TestID -> "convex-geometry-cone-without-a-ring"]
VerificationTest[libraryExample["sets.lib","","sizeSet(set(list(2,2,3)))"], 2, TestID -> "sets-remove-duplicates"]
VerificationTest[libraryExample["maxlike.lib", "ring r=0,(x),dp; intvec u=2,3; ideal I=likeIdeal(ideal(x,1-x),u); ideal J=5*x-2;",
	"size(reduce(I,std(J)))+size(reduce(J,std(I)))"], 0, TestID -> "binomial-likelihood-ideal"]
VerificationTest[libraryExample["hnoether.lib", "ring r=0,(x,y),ds; list C=invariants(develop(y^2-x^3));",
	"C[2]"], {2,3}, TestID -> "plane-branch-value-semigroup"]
VerificationTest[libraryExample["normal.lib", rationalPlane <> "list N=normal(ideal(y^2-x^3),\"isPrim\",\"wd\"); int cuspDelta=N[3][2]; def S=N[1][1]; setring S;",
	"reduce(normap[2]^2-normap[1]^3,std(norid))==0 && cuspDelta==1"],
	1, TestID -> "cusp-normalization-map-and-delta"]
VerificationTest[libraryExample["multigrading.lib", "intmat A[2][2]=2,0,0,3;", "smithNormalForm(A)"],
	{{1,0},{0,6}}, TestID -> "multigrading-smith-invariants"]
VerificationTest[libraryExample["dmod.lib", "ring r=0,(x),dp; list B=bernsteinBM(x^2);",
	"size(B[1])==2 && B[1][1]+B[1][2]==-3/2 && B[1][1]*B[1][2]==1/2 && B[2]==intvec(1,1)"],
	1, TestID -> "d-module-bernstein-sato-roots"]
VerificationTest[libraryExample["freegb.lib", rationalPlane <> "def F=freeAlgebra(r,5); setring F; poly c=x*y-y*x; ideal J=twostd(ideal(c));",
	"c!=0 && reduce(y*x*x-x*x*y,J)==0 && reduce(x*y*x,J)!=0"],
	1, TestID -> "letterplace-two-sided-ideal-of-a-free-algebra"]
