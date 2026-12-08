Get[FileNameJoin[{DirectoryName[$InputFileName], "doc-tools.wl"}]];
result = BuildPacletDocumentation[paclet, "Source" -> FileNameJoin[{repository, "docs", "en"}],
	"Definition" -> FileNameJoin[{repository, "docs", "ResourceDefinition.md"}],
	"Converter" -> ExpandFileName[converter], "Parallel" -> False, "Prune" -> True, "Dependencies" -> {parser}];
If[!AssociationQ[result] || Lookup[result,"Failed",{"Build"}] =!= {} || Lookup[result,"Flagged",<||>] =!= <||> ||
	Lookup[result,"Unevaluated",<||>] =!= <||> || Length[Lookup[result,"Notebooks",{}]] =!= Length[FileNames["*.md",FileNameJoin[{repository,"docs","en"}],Infinity]],
	Print[ToString[result,InputForm]]; Exit[1]];
Print[Length[result["Notebooks"]]," documentation notebooks built."];
