repository = DirectoryName[DirectoryName[$InputFileName]];
paclet = FileNameJoin[{repository,"SingularLink"}];
build = FileNameJoin[{repository,"build"}];
If[!DirectoryQ[build],CreateDirectory[build]];
pages = FileNames["*.nb",FileNameJoin[{paclet,"Documentation"}],Infinity];
sources = FileNames["*.md",FileNameJoin[{repository,"docs","en"}],Infinity];
If[pages === {} || Sort[FileBaseName /@ pages] =!= Sort[FileBaseName /@ sources],Print["Run make docs first."]; Exit[1]];
stage = CreateDirectory[];
result = WithCleanup[
	target = CreateDirectory[FileNameJoin[{stage,"SingularLink"}]];
	Scan[CopyDirectory[FileNameJoin[{paclet,#}],FileNameJoin[{target,#}]]&,{"Kernel","Resources","Tests","Documentation"}];
	CopyFile[FileNameJoin[{paclet,"PacletInfo.wl"}],FileNameJoin[{target,"PacletInfo.wl"}]];
	CreatePacletArchive[target,build],
	DeleteDirectory[stage,DeleteContents->True]
];
If[!StringQ[result] || !FileExistsQ[result], Print[ToString[result,InputForm]]; Exit[1]];
Print[result];
