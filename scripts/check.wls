repository = DirectoryName[DirectoryName[$InputFileName]];
paclet = FileNameJoin[{repository,"SingularLink"}];
PacletDirectoryLoad[paclet];
If[!TrueQ[Check[Needs["WolframInstitute`SingularLink`"];True,False]],Exit[1]];
files = Join[{FileNameJoin[{paclet,"PacletInfo.wl"}]},FileNames["*.wl",FileNameJoin[{paclet,"Kernel"}],Infinity],FileNames["*.wlt",FileNameJoin[{paclet,"Tests"}],Infinity],FileNames[{"*.wl","*.wls"},FileNameJoin[{repository,"scripts"}]]];
bad = Select[files,!TrueQ[SyntaxQ[ReadString[#]]]&];
If[bad =!= {},Print["Wolfram syntax errors in ",bad]; Exit[1]];
metadata = PacletObject[File[paclet]];
symbols = Last[StringSplit[#,"`"]]& /@ Names["WolframInstitute`SingularLink`*"];
pages = FileBaseName /@ FileNames["*.md",FileNameJoin[{repository,"docs","en","ReferencePages","Symbols"}]];
If[Sort[pages] =!= Sort[symbols] || symbols === {} || metadata["Name"] =!= "WolframInstitute/SingularLink" ||
	!FileExistsQ[metadata["AssetLocation","SingularBridge"]], Print["Check reference coverage and paclet resources."]; Exit[1]];
Print[Length[symbols]," public symbols documented; ",Length[files]," Wolfram files parsed."];
