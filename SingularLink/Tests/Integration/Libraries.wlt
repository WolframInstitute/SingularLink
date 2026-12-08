session=StartSingularSession[];
localRing=SingularPolynomialRing[session,0,{"x","y"},"ds"];
VerificationTest[SingularLoadLibrary[session,"sing.lib","Output"->"Discard"],Null,TestID->"singularity-library"]
cusp=SingularEvaluate[session,"y^2-x^3"];
VerificationTest[{SingularCall[session,"milnor",cusp],SingularCall[session,"tjurina",cusp]},{2,2},TestID->"cusp-milnor-and-tjurina"]
VerificationTest[SingularCall[session,"milnor",SingularEvaluate[session,"x*y"]],1,TestID->"node-milnor-number"]
VerificationTest[With[{example=SingularExecute[session,"example tjurina;","Output"->"Capture"]},
	AssociationQ[example] && StringQ[example["StandardOutput"]] && StringLength[example["StandardOutput"]]>0],True,TestID->"replay-upstream-library-example"]
ring=SingularPolynomialRing[session,101,{"x","y"}];
VerificationTest[SingularPolynomialRules[SingularEvaluate[session,"resultant(x^2-y,x-2,x)"]],{{0,1}->100,{0,0}->4},TestID->"resultant-in-prime-field"]
VerificationTest[SingularExecute[session,"ring mappedFrom=0,(x,y),dp; poly source=x*y+1; ring mappedTo=0,(u,v),dp; map phi=mappedFrom,u^2,v^3;"],Null,TestID->"explicit-native-map"]
VerificationTest[SingularPolynomialRules[SingularEvaluate[session,"phi(source)"]],{{2,3}->1,{0,0}->1},TestID->"map-image-sparse-data"]
VerificationTest[SingularLoadLibrary[session,"primdec.lib","Output"->"Discard"],Null,TestID->"multiple-libraries"]
VerificationTest[SingularCall[session,"size",SingularCall[session,"Primdec::primdecGTZ",SingularEvaluate[session,"ideal(u*v)"]]],2,TestID->"package-qualified-native-call"]
DeleteObject[session];
