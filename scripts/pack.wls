Get[FileNameJoin[{DirectoryName[$InputFileName], "doc-tools.wl"}]];
restore = Rest[$ScriptCommandLine] === {"restore"};
result = Block[{$CloudConnected = False}, DeployPacletResource[paclet, "DryRun" -> True,
	"Build" -> !restore, "Parallel" -> False]];
If[!AssociationQ[result] || !TrueQ[result["Load"]["OK"]] || result["Documentation"]["Missing"] =!= {} ||
	result["Documentation"]["Flagged"] =!= <||> || !FileExistsQ[result["Archive"]],
	Print["PacletPage could not verify the archive: ", InputForm[result]]; Exit[1]];
build = FileNameJoin[{repository, "build"}];
If[!DirectoryQ[build], CreateDirectory[build]];
archive = FileNameJoin[{build, "common", FileNameTake[result["Archive"]]}];
If[!DirectoryQ[DirectoryName[archive]], CreateDirectory[DirectoryName[archive]]];
If[restore,
	If[!FileExistsQ[archive] || !SameQ @@ (FileHash[#,"SHA256"]& /@ {archive,result["Archive"]}),
		Print["The restored build differs from the tested paclet."]; Exit[1]],
	If[!StringQ[CopyFile[result["Archive"], archive, OverwriteTarget -> True]], Exit[1]]];
Print[archive];
