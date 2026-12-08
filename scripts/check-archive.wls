script = ExpandFileName[$InputFileName];
repository = DirectoryName[DirectoryName[script]];
base = Environment["SINGULARLINK_CHECK_BASE"];

(* PacletInstall uses the kernel's startup paclet base. Start a fresh kernel and
   verify its actual base before allowing the installation. *)
If[!StringQ[base] || base === "",
	base = CreateDirectory[];
	entitlement = Environment["WOLFRAMSCRIPT_ENTITLEMENTID"];
	license = If[StringQ[entitlement] && StringLength[entitlement] > 0,
		{"-pwfile","!cloudlm.wolfram.com","-entitlement",entitlement}, {}];
	result = WithCleanup[
		RunProcess[Join[{First[$CommandLine],"-noinit","-noprompt"},license,{"-pacletbase",base,"-script",script}],
			ProcessEnvironment -> Append[Association[GetEnvironment[]],"SINGULARLINK_CHECK_BASE" -> base]],
		DeleteDirectory[base,DeleteContents->True]];
	WriteString[$Output,result["StandardOutput"] <> result["StandardError"]];
	Exit[result["ExitCode"]]
];
If[!MemberQ[Partition[$CommandLine,2,1],{"-pacletbase",base}] ||
	ExpandFileName[$UserBasePacletsDirectory] =!= ExpandFileName[base] ||
	PacletFind["WolframInstitute/SingularLink"] =!= {}, Print["An isolated paclet base is required."]; Exit[1]];
version = PacletObject[File[FileNameJoin[{repository,"SingularLink"}]]]["Version"];
archive = FileNameJoin[{repository,"build","WolframInstitute__SingularLink-" <> $SystemID <> "-" <> version <> ".paclet"}];
If[!FileExistsQ[archive],Print["Build the current paclet archive first."]; Exit[1]];
installed = PacletInstall[File[archive],UpdatePacletSites->False];
If[!MatchQ[installed,_PacletObject] || !StringStartsQ[ExpandFileName[installed["Location"]],ExpandFileName[base] <> $PathnameSeparator],
	Print["PacletInstall did not use the isolated repository."]; Exit[1]];
Needs["WolframInstitute`SingularLink`"]
kernelFile = FindFile["WolframInstitute`SingularLink`"];
pages = FileNames["*.nb",FileNameJoin[{installed["Location"],"Documentation"}],Infinity];
sources = FileNames["*.md",FileNameJoin[{repository,"docs","en"}],Infinity];
If[!StringQ[kernelFile] || !StringStartsQ[ExpandFileName[kernelFile],installed["Location"] <> $PathnameSeparator] ||
	Sort[FileBaseName /@ pages] =!= Sort[FileBaseName /@ sources],Print["Archive content check failed."]; Exit[1]];
expected = FileNameJoin[{installed["Location"],"Resources","Runtime","bin",If[$OperatingSystem === "Windows","Singular.exe","Singular"]}];
SetEnvironment["SINGULARLINK_EXECUTABLE" -> None];
If[installed["Qualifier"] =!= $SystemID || !FileExistsQ[expected], Print["Missing platform runtime."]; Exit[1]];
If[$OperatingSystem =!= "Windows", RunProcess[{"/bin/chmod","u-x,g-x,o-x",expected}]];
probe = StartSingularSession[];
If[!MatchQ[probe,_SingularSession] || probe["Executable"] =!= expected, Print["The installed paclet did not start its own Singular: ",InputForm[probe]]; Exit[1]];
SingularPolynomialRing[probe,0,{"x","y"}];
If[SingularEvaluate[probe,"vdim(std(ideal(x^2, y^3)))"] =!= 6, Print["The README example failed."]; Exit[1]];
Print["Bundled Singular ",probe["Version"]," from ",expected," returned 6."];
DeleteObject[probe];
suites = Sort@FileNames["*.wlt",FileNameJoin[{installed["Location"],"Tests"}],Infinity];
testFiles[dir_] := FileNameDrop[#, FileNameDepth[dir]]& /@ Sort@FileNames["*.wlt",dir,Infinity];
If[testFiles[FileNameJoin[{repository,"SingularLink","Tests"}]] =!= testFiles[FileNameJoin[{installed["Location"],"Tests"}]],
	Print["The installed archive is missing test files from the source tree."]; Exit[1]];
reports = TestReport[#,ProgressReporting->False]& /@ suites;
If[suites === {} || !AllTrue[reports,MatchQ[#,_TestReportObject] && #["TestsSucceededCount"]>0 && #["TestsFailedCount"]===0&],
	Scan[Function[report,Scan[If[#["Outcome"] =!= "Success",Print[#["TestID"]," ",ToString[#["ActualOutput"],InputForm]]]&,Values[report["TestResults"]]]],reports]; Exit[1]];
Print[StringJoin[IntegerString[Total[#["TestsSucceededCount"]& /@ reports]]," tests passed from the installed archive with ",IntegerString[Length[pages]]," documentation pages."]];
