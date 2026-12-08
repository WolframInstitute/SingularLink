Needs["PacletTools`"];
repo = DirectoryName[DirectoryName[$InputFileName]];
base = FileNameJoin[{repo,"SingularLink","build","WolframInstitute__SingularLink"}];
args = Rest[$ScriptCommandLine];
systems = If[args === {}, {$SystemID}, args];
If[!DirectoryQ[base], Print["Build the documentation and common paclet first."]; Exit[1]];
runRuntime[args__String] := Module[{r = RunProcess[{"python3", FileNameJoin[{repo,"scripts","runtime.py"}],args}]},
	If[r["ExitCode"] =!= 0, Print[r["StandardError"]]; Throw[$Failed]]];
makeBundle[system_String] := Module[{temporary = CreateDirectory[], source, info, handlers, result, archive, target},
	WithCleanup[
		source = CopyDirectory[base, FileNameJoin[{temporary,"source"}]];
		DeleteFile[FileNameJoin[{source,"PacletManifest.wl"}]];
		info = KeyDrop[First[PacletObject[File[source]]], "Location"];
		Put[PacletObject[Join[info, <|"Qualifier" -> system, "SystemID" -> system,
			"Extensions" -> Append[info["Extensions"], {"Asset", "Root" -> "Resources", "Assets" -> {{"SingularRuntime","Runtime"}}}]|>]],
			FileNameJoin[{source,"PacletInfo.wl"}]];
		runRuntime["extract",system,FileNameJoin[{source,"Resources","Runtime"}]];
		(* PacletPage has already evaluated, rendered and indexed these pages. *)
		handlers = PacletTools`$PacletExtensionHandlers;
		handlers["Documentation","Build"] = Function[{ext,root,built,files},
			If[StringQ[CopyDirectory[FileNameJoin[{root,"Documentation"}], FileNameJoin[{built,"Documentation"}]]],
				Success["Documentation",<||>], $Failed]];
		result = PacletTools`PacletBuild[source, FileNameJoin[{temporary,"out"}], PacletTools`PacletExtensionHandlers -> handlers];
		If[!MatchQ[result,_Success], Print[InputForm[result]]; Throw[$Failed]];
		archive = result["PacletArchive"];
		runRuntime["verify",system,archive];
		target = FileNameJoin[{repo,"build",FileNameTake[archive]}];
		If[!StringQ[CopyFile[archive,target,OverwriteTarget->True]], Throw[$Failed]];
		Print[target],
		DeleteDirectory[temporary, DeleteContents -> True]]
];
If[Catch[Scan[makeBundle,systems]] === $Failed, Exit[1]];
