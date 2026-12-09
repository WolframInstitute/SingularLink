publisher = DirectoryName[ExpandFileName[$InputFileName]];
Get[FileNameJoin[{Directory[], "scripts", "doc-tools.wl"}]];
version = PacletObject[File[paclet]]["Version"];
If[Environment["GITHUB_ACTIONS"] =!= "true" || Environment["SINGULARLINK_RELEASE_TAG"] =!= "v" <> version,
	Print["Publishing requires the verified release tag."]; Exit[1]];
account = Environment["WOLFRAM_CLOUD_USER"];
password = Environment["WOLFRAM_CLOUD_PASSWORD"];
If[!AllTrue[{account,password}, StringQ[#] && # =!= "" &], Print["Configure the Wolfram Cloud publishing credentials."]; Exit[1]];
Quiet[CloudConnect[account, password]];
Clear[password];
If[!TrueQ[$CloudConnected], Print["The publishing account could not be authenticated."]; Exit[1]];
result = PublishPacletPage[paclet, "SingularLink", "Account" -> account, "Build" -> False,
	"ResourceOptions" -> {"Build" -> False, "Parallel" -> False},
	"CheckOptions" -> {"Wait" -> 600}];
If[!AssociationQ[result] || !TrueQ[result["Resource"]["Deployed"]] || !TrueQ[result["Check"]["OK"]],
	Print["The resource or its published pages failed their checks."]; Exit[1]];
Get[FileNameJoin[{publisher,"platform-resources.wl"}]];
systems = RunProcess[{"python3",FileNameJoin[{repository,"scripts","runtime.py"}],"systems"}];
If[systems["ExitCode"] =!= 0, Print[systems["StandardError"]]; Exit[1]];
attached = Catch[publishPlatforms[result["Resource"]["Resource"], PacletObject[File[paclet]], StringSplit[systems["StandardOutput"]]]];
If[attached =!= True, Print[attached]; Exit[1]];
Print[result["Site"]["Site"]];
