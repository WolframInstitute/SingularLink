(* The resource description is evaluated on the installing computer. PacletPage also reads this literal form. *)
platformDescription[records_Association] := Replace[
	With[{entries = records}, HoldComplete[If[KeyExistsQ[entries,$SystemID], ResourceObject[entries[$SystemID]],
		Failure["UnsupportedSystem", <|"MessageTemplate" -> "SingularLink has no release for `1`.", "MessageParameters" -> {$SystemID}|>]]]],
	HoldComplete[expr_] :> ToString[Unevaluated[expr], InputForm]];

upload[file_String, name_String, mime_String] := Module[{object, downloaded},
	object = CopyFile[file,CloudObject[name,Permissions->"Public"],OverwriteTarget->True,"MIMEType"->mime];
	If[!MatchQ[object,_CloudObject] || SetPermissions[object, All -> "Read"] === $Failed, Throw["Upload failed for " <> name]];
	downloaded = CreateTemporary[];
	WithCleanup[
		(* Wolfram Cloud marks .tar.gz files with Content-Encoding. Compare the public archive bytes. *)
		If[RunProcess[{"curl", "--fail", "--silent", "--show-error", "--location", "--header", "Accept-Encoding: identity",
			"--output", downloaded, First[object]}, "ExitCode"] =!= 0 || FileHash[downloaded,"SHA256"] =!= FileHash[file,"SHA256"],
			Throw["Public download differs for " <> name]],
		If[FileExistsQ[downloaded],DeleteFile[downloaded]]];
	object
];

publishPlatforms[resource_, info_PacletObject, systems_List] := Module[{directory, version, path, folder, source, records, file, object, metadata, selected},
	directory = FileNameJoin[{repository,"build","release"}];
	version = info["Version"];
	(* The documentation site at SingularLink is a file in the publishing account. *)
	path = "PacletReleases/SingularLink/" <> version;
	folder = CloudObject[path];
	If[FileType[folder] === None, CreateDirectory[folder]];
	If[FileType[folder] =!= Directory, Throw["Could not open the release directory " <> path]];
	source = upload[FileNameJoin[{directory,"SingularLink-runtime-sources.tar.gz"}],path <> "/SingularLink-runtime-sources.tar.gz","application/gzip"];
	records = AssociationMap[Function[system, With[{name = "WolframInstitute__SingularLink-" <> system <> "-" <> version <> ".paclet"},
		Join[KeyTake[First[info],{"Name","Version","Description","PublisherID","WolframVersion"}],
			<|"UUID" -> CreateUUID[], "ResourceType" -> "Paclet", "SystemID" -> system, "Autoload" -> True,
				"PacletFile" -> upload[FileNameJoin[{directory,name}],path <> "/" <> name,"application/zip"], "SourceURL" -> First[source]|>]]], systems];
	file = FileNameJoin[{repository,"build","platforms.wl"}];
	If[!StringQ[Export[file,platformDescription[records],"Text"]],Throw["Could not write platform resource description"]];
	selected = upload[file,path <> "/platforms.wl","text/plain"];
	object = CloudObject[resource];
	metadata = Association[Lookup[Options[object, MetaInformation], MetaInformation]];
	If[!AssociationQ[metadata] || !MatchQ[SetOptions[object, MetaInformation -> Append[metadata,"ResourceLocation" -> selected]],{__Rule}],
		Throw["Could not attach platform downloads to the resource"]];
	If[ResourceObject[resource]["PacletFile"] =!= records[$SystemID]["PacletFile"],Throw["The resource selected the wrong platform"]];
	True
];
