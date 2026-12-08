script = ExpandFileName[$InputFileName];
repository = DirectoryName[DirectoryName[script]];
base = Environment["SINGULARLINK_CHECK_BASE"];

(* PacletInstall uses the kernel's startup paclet base. Start a fresh kernel and
   verify its actual base before allowing the installation. *)
If[!StringQ[base] || base === "",
	scratch = CreateDirectory[];
	entitlement = Environment["WOLFRAMSCRIPT_ENTITLEMENTID"];
	license = If[StringQ[entitlement] && StringLength[entitlement] > 0,
		{"-pwfile","!cloudlm.wolfram.com","-entitlement",entitlement}, {}];
	WithCleanup[
		Do[
			base = CreateDirectory[FileNameJoin[{scratch, mode}]];
			result = RunProcess[Join[{First[$CommandLine],"-noinit","-noprompt"},license,{"-pacletbase",base,"-script",script}],
				ProcessEnvironment -> Join[Association[GetEnvironment[]], <|"SINGULARLINK_CHECK_BASE" -> base,
					"SINGULARLINK_CHECK_MODE" -> mode|>]];
			WriteString[$Output,result["StandardOutput"] <> result["StandardError"]];
			If[result["ExitCode"] =!= 0, Break[]],
			{mode, {"fresh", "upgrade"}}],
		DeleteDirectory[scratch,DeleteContents->True]];
	Exit[result["ExitCode"]]
];
If[!MemberQ[Partition[$CommandLine,2,1],{"-pacletbase",base}] ||
	ExpandFileName[$UserBasePacletsDirectory] =!= ExpandFileName[base] ||
	PacletFind["WolframInstitute/SingularLink"] =!= {}, Print["An isolated paclet base is required."]; Exit[1]];
version = PacletObject[File[FileNameJoin[{repository,"SingularLink"}]]]["Version"];
archive = FileNameJoin[{repository,"build","WolframInstitute__SingularLink-" <> $SystemID <> "-" <> version <> ".paclet"}];
If[!FileExistsQ[archive],Print["Build the current paclet archive first."]; Exit[1]];
upgrade = Environment["SINGULARLINK_CHECK_MODE"] === "upgrade";
If[upgrade,
	(* The original 0.1.0 paclet had no platform qualifier. Check the package choice
	   made by a normal install when that version is already in the repository. *)
	previous = CreateDirectory[FileNameJoin[{base,"previous"}]];
	Put[PacletObject[<|"Name" -> "WolframInstitute/SingularLink", "Version" -> "0.1.0"|>],
		FileNameJoin[{previous,"PacletInfo.wl"}]];
	previous = PacletInstall[File[CreatePacletArchive[previous,base]],UpdatePacletSites->False];
	If[!MatchQ[previous,_PacletObject] || previous["Version"] =!= "0.1.0", Print["Could not install the upgrade fixture."]; Exit[1]]];
installed = PacletInstall[File[archive],UpdatePacletSites->False];
If[!MatchQ[installed,_PacletObject] || !StringStartsQ[ExpandFileName[installed["Location"]],ExpandFileName[base] <> $PathnameSeparator],
	Print["PacletInstall did not use the isolated repository."]; Exit[1]];
If[PacletObject["WolframInstitute/SingularLink"]["Location"] =!= installed["Location"],
	Print["Wolfram selected a different installed copy of SingularLink."]; Exit[1]];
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
If[upgrade, Print["Upgraded from the unqualified 0.1.0 paclet and ran the bundled program."]; Exit[0]];
suites = Sort@FileNames["*.wlt",FileNameJoin[{installed["Location"],"Tests"}],Infinity];
testFiles[dir_] := FileNameDrop[#, FileNameDepth[dir]]& /@ Sort@FileNames["*.wlt",dir,Infinity];
If[testFiles[FileNameJoin[{repository,"SingularLink","Tests"}]] =!= testFiles[FileNameJoin[{installed["Location"],"Tests"}]],
	Print["The installed archive is missing test files from the source tree."]; Exit[1]];
reports = TestReport[#,ProgressReporting->False]& /@ suites;
If[suites === {} || !AllTrue[reports,MatchQ[#,_TestReportObject] && #["TestsSucceededCount"]>0 && #["TestsFailedCount"]===0&],
	Scan[Function[report,Scan[If[#["Outcome"] =!= "Success",Print[#["TestID"]," ",ToString[#["ActualOutput"],InputForm]]]&,Values[report["TestResults"]]]],reports]; Exit[1]];
Print[StringJoin[IntegerString[Total[#["TestsSucceededCount"]& /@ reports]]," tests passed from the installed archive with ",IntegerString[Length[pages]]," documentation pages."]];
