(* ::Package:: *)
PackageScoped[{linkFailure, checked, rejecting, rejected, nativeQuote, rawExchange, readUTF8,
	locateExecutable, bundledExecutable, validTimeQ, checkSource, bridgePath, checkOptions, finishProcess, transportFailure, nativeFileName}];

linkFailure[tag_String, message_String, extra_Association : <||>] :=
	Failure[tag, Join[<|"MessageTemplate" -> message|>, extra]]

SetAttributes[rejecting, HoldFirst]
rejecting[body_] := Catch[body, linkError]
rejected[tag_String, message_String, extra_Association : <||>] := Throw[linkFailure[tag, message, extra], linkError]
checked[value_Failure] := Throw[value, linkError]
checked[value_] := value

checkOptions[symbol_Symbol, rules_List] :=
	If[!SubsetQ[First /@ Options[symbol], First /@ Flatten[rules]],
		rejected["SingularInvalidOption", "An option is unknown.", <|"Function" -> symbol, "Options" -> rules|>]]

validTimeQ[seconds_] := seconds === Infinity ||
	(MatchQ[seconds, _Integer | _Rational | _Real] && TrueQ[0 < seconds < Infinity])

checkSource[value_String] := If[StringContainsQ[value, FromCharacterCode[0]],
	rejected["SingularInvalidString", "Singular source and strings cannot contain a null byte."]]
(* Singular treats a backslash at the physical end of a line as a continuation,
   even inside a quoted string. Close the literal before that line break. *)
nativeQuote[value_String] := (checkSource[value]; "\"" <> StringReplace[value, {
	"\\\n" -> "\\\\\"+\"\n", "\\\r" -> "\\\\\"+\"\r", "\\" -> "\\\\", "\"" -> "\\\""}] <> "\"")

bridgePath[] := PacletObject["WolframInstitute/SingularLink"]["AssetLocation", "SingularBridge"]
nativeFileName[path_String] := If[$OperatingSystem === "Windows", StringReplace[path, "\\" -> "/"], path]

(* PacletInstall can clear the execute bit on Unix. Repair only the binary shipped in this paclet. *)
bundledExecutable[path_String] := Module[{permissions},
	If[FileType[path] =!= File,
		rejected["SingularExecutableNotFound", "The bundled Singular program is missing. Reinstall SingularLink."]];
	If[$OperatingSystem =!= "Windows",
		permissions = Lookup[FileInformation[path], "UnixPermissionsString", ""];
		If[!StringContainsQ[permissions, "x"] && Quiet[Check[RunProcess[{"/bin/chmod", "u+x", path}, "ExitCode"], $Failed]] =!= 0,
			rejected["SingularStartFailed", "The bundled Singular program cannot be made executable.", <|"Path" -> path|>]]];
	path
]

locateExecutable[requested_] := Module[{override, directories, candidates, executable, paclet, runtime},
	override = If[requested === Automatic, Environment["SINGULARLINK_EXECUTABLE"], requested];
	If[requested =!= Automatic || (StringQ[override] && override =!= ""),
		If[!StringQ[override] || override === "" || FileType[ExpandFileName[override]] =!= File,
			rejected["SingularExecutableNotFound", "The selected Singular executable does not exist.", <|"Path" -> override|>]];
		Return[ExpandFileName[override]]];
	executable = If[$OperatingSystem === "Windows", "Singular.exe", "Singular"];
	paclet = PacletObject["WolframInstitute/SingularLink"];
	If[paclet["Qualifier"] === $SystemID,
		runtime = FileNameJoin[{paclet["Location"], "Resources", "Runtime", "bin", executable}];
		Return[bundledExecutable[runtime]]];
	(* A source checkout can also run against an existing local installation. *)
	directories = StringSplit[Replace[Environment["PATH"], Except[_String] -> ""], If[$OperatingSystem === "Windows", ";", ":"]];
	candidates = FileNameJoin[{#, executable}] & /@ DeleteDuplicates[Join[
		DeleteCases[directories, ""], If[$OperatingSystem === "MacOSX", {"/opt/homebrew/bin", "/usr/local/bin", "/opt/local/bin"}, {}]]];
	Replace[SelectFirst[candidates, FileType[#] === File &, None], None :> rejected["SingularExecutableNotFound",
		"Install the SingularLink paclet for this system or specify the path to Singular."]]
]

readUTF8[path_String] := Module[{bytes = Quiet@Check[BinaryReadList[path, "Byte"], $Failed]},
	If[ListQ[bytes], Quiet@Check[FromCharacterCode[bytes, "UTF-8"], $Failed], $Failed]]

finishProcess[process_ProcessObject] := If[ProcessStatus[process] === "Running", Quiet[KillProcess[process]]]

channelText[stream_InputStream] := Replace[Quiet[ReadByteArray[stream, EndOfBuffer]],
	{bytes_ByteArray :> FromCharacterCode[Normal[bytes],"ISO8859-1"], _ -> ""}]
decodedOutput[text_String] := Module[{bytes = ToCharacterCode[text,"ISO8859-1"]},
	Quiet@Check[FromCharacterCode[bytes,"UTF-8"], ByteArray[bytes]]]
writeSource[path_String, source_String] := Quiet@Check[
	Module[{stream = OpenWrite[path, BinaryFormat -> True]},
		WithCleanup[BinaryWrite[stream, ToCharacterCode[source,"UTF-8"], "Byte"]; True, Close[stream]]], False]

transportFailure[tag_String, message_String, extra_Association : <||>] :=
	linkFailure[tag, message, Append[extra, "SessionStopped" -> True]]

(* Each execute runs at global scope. Singular unwinds execute on a language error.
   The next top-level statement reports the completion flag even after that unwind. *)
rawExchange[record_Association, program_String, seconds_?validTimeQ, source_String] := Module[
	{process = record["Process"], marker, command, output, errors, deadline, tail = "",
		ending, drained, pieces, status, logs, streams, chunk, emitted, endings},
	marker = "SLINK" <> StringDelete[CreateUUID[], "-"];
	If[!TrueQ[writeSource[source,"execute(" <> nativeQuote[program <> "\n;\nslinkRequestDone=1;\n"] <> ");\n"]],
		transportFailure["SingularTransportError", "The request file could not be written."],
		command = "slinkRequestDone=0;\n<" <> nativeQuote[nativeFileName[source]] <> ";\nprint(\"" <> marker <> "\"+string(slinkRequestDone));";
		streams = {ProcessConnection[process, "StandardOutput"], ProcessConnection[process, "StandardError"]};
		endings = Flatten[Outer[StringJoin, {marker}, {"0", "1"}, {"\r\n", "\n"}]];
		deadline = AbsoluteTime[] + seconds;
		drained = TimeConstrained[
			If[Quiet@Check[BinaryWrite[ProcessConnection[process,"StandardInput"],ToCharacterCode[command <> "\n","UTF-8"],"Byte"]; True, False],
				Reap[
					While[True,
						{chunk, emitted} = channelText /@ streams;
						If[chunk =!= "", Sow[chunk, "out"]; tail = StringTake[tail <> chunk, -Min[StringLength[tail]+StringLength[chunk], StringLength[marker]+3]]];
						If[emitted =!= "", Sow[emitted, "err"]];
						ending = SelectFirst[endings, StringEndsQ[tail, #] &, None];
						If[StringQ[ending], Sow[channelText[Last[streams]], "err"]; Break[]];
						If[AbsoluteTime[] >= deadline, ending = "Timeout"; Break[]];
						If[chunk === "" && emitted === "",
							If[ProcessStatus[process] =!= "Running", ending = "Stopped"; Break[]];
							Pause[0.001]]
					], _, Rule
				],
				$Failed
			], seconds, $TimedOut];
		Which[
			drained === $TimedOut || ending === "Timeout", transportFailure["SingularTimeout", "The Singular request exceeded its time limit."],
			drained === $Failed, transportFailure["SingularProcessStopped", "The request could not be sent to Singular."],
			True,
				pieces = Association[Last[drained]];
				output = StringJoin[Lookup[pieces, "out", {}]];
				errors = StringJoin[Lookup[pieces, "err", {}]];
				status = If[ending === "Stopped", "Stopped", StringTake[ending, {StringLength[marker]+1}]];
				logs = <|"StandardOutput" -> decodedOutput[If[status === "Stopped", output, StringDrop[output, -StringLength[ending]]]], "StandardError" -> decodedOutput[errors]|>;
				Switch[status,
					"1", If[StringContainsQ[errors, StartOfLine ~~ WhitespaceCharacter... ~~ "?" ~~ " "],
						linkFailure["SingularEvaluationError", "Singular reported an error during the request.", logs], logs],
					"0", linkFailure["SingularEvaluationError", "Singular could not complete the request.", logs],
					_, transportFailure["SingularProcessStopped", "Singular exited before completing the request.", logs]]
		]
	]
]
