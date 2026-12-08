repository = DirectoryName[DirectoryName[$InputFileName]];
paclet = FileNameJoin[{repository,"SingularLink"}];
PacletDirectoryLoad[paclet];
Needs["WolframInstitute`PacletPage`"]
converter = Environment["SINGULARLINK_DOC_CONVERTER"];
options = If[StringQ[converter] && converter =!= "", {"Converter" -> ExpandFileName[converter]}, {}];
result = BuildPacletDocumentation[paclet, "Source" -> FileNameJoin[{repository,"docs","en"}],
	"Definition" -> None, "Parallel" -> False, "Prune" -> True, "Dependencies" -> {"Wolfram/Parser"}, Sequence @@ options];
If[!AssociationQ[result] || Lookup[result,"Failed",{"Build"}] =!= {} || Lookup[result,"Flagged",<||>] =!= <||> ||
	Lookup[result,"Unevaluated",<||>] =!= <||> || Length[Lookup[result,"Notebooks",{}]] =!= Length[FileNames["*.md",FileNameJoin[{repository,"docs","en"}],Infinity]],
	Print[ToString[result,InputForm]]; Exit[1]];
Print[Length[result["Notebooks"]]," documentation notebooks built."];
