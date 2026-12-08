session = StartSingularSession[];
VerificationTest[SingularEvaluate[session,"defined(basering)"],0,TestID->"no-implicit-ring"]
VerificationTest[SingularExecute[session,"intmat emptyRows[0][3]; intmat emptyColumns[3][0];"],Null,TestID->"empty-matrix-setup"]
empty = SingularEvaluate[session,"emptyRows"];
VerificationTest[{empty["Type"],SingularCall[session,"nrows",empty],SingularCall[session,"ncols",empty],Normal[empty][[1]]},
	{"intmat",0,3,"SingularConversionUnavailable"},TestID->"preserve-zero-row-matrix-shape"]
VerificationTest[SingularEvaluate[session,"emptyColumns"],{{},{},{}},TestID->"preserve-zero-column-matrix-shape"]
VerificationTest[FailureQ[SingularExecute[session,"if(1){int k=\"bad\";} print(\"after\");"]],True,TestID->"nested-block-error-with-completion"]
VerificationTest[SingularEvaluate[session,"6*7"],42,TestID->"nested-error-recovery"]
VerificationTest[Module[{directory = CreateDirectory[], library, loaded},
	WithCleanup[
		library = FileNameJoin[{CreateDirectory[FileNameJoin[{directory,"folder with spaces"}]],"localtest.lib"}];
		Export[library,"proc localCube(int n){return(n^3);}\n","Text"];
		loaded=SingularLoadLibrary[session,library]; {loaded,SingularCall[session,"localCube",-3]},
		DeleteDirectory[directory,DeleteContents->True]]
],{Null,-27},TestID->"library-path-with-spaces"]
VerificationTest[Module[{interrupted = StartSingularSession[], outcome},
	WithCleanup[
		outcome = CheckAbort[TimeConstrained[SingularExecute[interrupted,"while(1){}",TimeConstraint->Infinity],1/4,Abort[]],"cancelled"];
		{outcome,interrupted["Status"],SingularEvaluate[interrupted,"1"][[1]]},
		DeleteObject[interrupted]]
],{"cancelled","Stopped","SingularSessionClosed"},TestID->"external-abort-discards-session"]
VerificationTest[SingularEvaluate[session,"6*7"],42,TestID->"sibling-survives-abort"]
VerificationTest[Module[{broken=StartSingularSession[], result},
	WithCleanup[
		SingularExecute[broken,"kill slinkFormat; proc slinkFormat(def v,string mode,string file){write(\":w \"+file,\"broken\");return(0);}"];
		result=SingularEvaluate[broken,"1"];
		{result[[1]],broken["Status"]},
		DeleteObject[broken]]
],{"SingularProtocolError","Stopped"},TestID->"malformed-payload-invalidates-session"]
ring=SingularPolynomialRing[session,0,{"x","y"}];
SingularExecute[session,"poly original=x^2+y;"];
held=SingularEvaluate[session,"original"];
VerificationTest[{SingularExecute[session,"original=0;"],SingularPolynomialRules[held]},{Null,{{2,0}->1,{0,1}->1}},TestID->"retained-value-survives-reassignment"]
VerificationTest[Module[{before,after},
	before=SingularEvaluate[session,"size(names(basering))"];
	Table[SingularEvaluate[session,"poly(notDefined)"],{8}];
	after=SingularEvaluate[session,"size(names(basering))"];
	after===before
],True,TestID->"failed-declarations-release-bindings"]
VerificationTest[{DeleteObject[ring],SingularSetRing[held],SingularPolynomialRules[held]},
	{Null,Null,{{2,0}->1,{0,1}->1}},TestID->"value-outlives-ring-handle"]
VerificationTest[{DeleteObject[session],Normal[held][[1]],DeleteObject[held]},{Null,"SingularObjectUnavailable",Null},TestID->"close-invalidates-children"]
