repository = DirectoryName[DirectoryName[$InputFileName]];
paclet = FileNameJoin[{repository,"SingularLink"}];
PacletDirectoryLoad[paclet];
Needs["WolframInstitute`SingularLink`"]
args = Rest[$ScriptCommandLine];
mode = If[args === {}, "offline", First[args]];
If[!MemberQ[{"offline","live"},mode], Print["Use offline or live, optionally followed by suite names."]; Exit[2]];
directory = FileNameJoin[Join[{paclet,"Tests"},If[mode === "live",{"Integration"},{}]]];
files = If[Length[args] > 1, FileNameJoin[{directory,# <> ".wlt"}]& /@ Rest[args], Sort@FileNames["*.wlt",directory]];
If[files === {} || !AllTrue[files, FileExistsQ], Print["No matching test files."]; Exit[2]];
If[mode === "live",
	probe = StartSingularSession[];
	If[FailureQ[probe], Print[ToString[probe,InputForm]]; Exit[1]];
	Print["Singular ",probe["Version"]," via ",probe["Executable"]]; DeleteObject[probe]];
reports = Table[
	report = TestReport[file, ProgressReporting -> False];
	If[!MatchQ[report,_TestReportObject], Print["Could not read ",file]; Exit[1]];
	Print[FileBaseName[file],"  ",report["TestsSucceededCount"]," passed, ",report["TestsFailedCount"]," failed"];
	Scan[If[#["Outcome"] =!= "Success", Print[#["TestID"],"  ",ToString[#["ActualOutput"],InputForm],"  ",ToString[#["ActualMessages"],InputForm]]]&,Values[report["TestResults"]]];
	report, {file,files}];
Exit[If[AllTrue[reports, #["TestsSucceededCount"] > 0 && #["TestsFailedCount"] === 0 &],0,1]]
