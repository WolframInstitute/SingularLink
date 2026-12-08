(* ::Package:: *)
PackageExported[{StartSingularSession, SingularSession}];
PackageScoped[{sessionRecord, sessionID, setRecord, runRequest, invalidArguments, objectInfo, registerObject, forgetObject, parseWire}];

StartSingularSession::usage = "StartSingularSession[] starts an independent Singular interpreter. \"Executable\" selects the program and TimeConstraint sets the default request timeout in seconds.";
SingularSession::usage = "SingularSession[id] represents a running Singular process. session[\"Properties\"] lists its properties. DeleteObject[session] closes it and releases its values.";
invalidArguments[symbol_Symbol] := linkFailure["SingularInvalidArguments", "The arguments are invalid.", <|"Function" -> symbol|>]
Options[StartSingularSession] = {"Executable" -> Automatic, TimeConstraint -> 30};

$sessions = <||>;
sessionID[SingularSession[id_String]] := id
sessionID[_] := rejected["SingularInvalidSession", "The expression is not a Singular session."]
sessionRecord[id_String] := Lookup[$sessions, id, <||>]
setRecord[id_String, key_String, value_] := ($sessions[id] = Append[$sessions[id], key -> value])
registerObject[id_String, name_String, entry_Association] := setRecord[id, "Objects", Append[$sessions[id]["Objects"], name -> entry]]
forgetObject[id_String, name_String] := setRecord[id, "Objects", KeyDrop[$sessions[id]["Objects"], name]]
objectInfo[id_String, name_String] := Lookup[Lookup[sessionRecord[id], "Objects", <||>], name, Missing["Released"]]

stopSession[id_String, status_String] := Module[{record = sessionRecord[id]},
	If[MatchQ[Lookup[record, "Process"], _ProcessObject], finishProcess[record["Process"]]];
	If[StringQ[Lookup[record, "Directory"]] && DirectoryQ[record["Directory"]],
		Quiet[DeleteDirectory[record["Directory"], DeleteContents -> True]]];
	If[status === "Closed", KeyDropFrom[$sessions, id],
		$sessions[id] = Join[KeyDrop[record, {"Process", "Directory", "Objects"}], <|"Status" -> status|>]];
	Null
]

sessionStatus[id_String] := Module[{record = sessionRecord[id], status},
	status = Lookup[record, "Status", "Closed"];
	If[status === "Ready" && ProcessStatus[record["Process"]] =!= "Running",
		stopSession[id, "Stopped"]; "Stopped", status]
]

StartSingularSession[opts : OptionsPattern[]] := rejecting@Module[
	{executable, seconds, directory, process, id, session, keep = False, greeting, bridge},
	checkOptions[StartSingularSession, {opts}];
	seconds = OptionValue[TimeConstraint];
	If[!validTimeQ[seconds], rejected["SingularInvalidOption", "TimeConstraint must be a positive number of seconds or Infinity."]];
	executable = locateExecutable[OptionValue["Executable"]];
	bridge = Quiet@Check[bridgePath[], $Failed];
	If[!StringQ[bridge] || !FileExistsQ[bridge], rejected["SingularStartFailed", "The paclet's Singular bridge file is missing."]];
	id = CreateUUID[];
	session = SingularSession[id];
	WithCleanup[
		directory = Quiet@Check[CreateDirectory[], $Failed];
		If[!StringQ[directory], rejected["SingularStartFailed", "A private request directory could not be created."]];
		process = Quiet@Check[StartProcess[{executable, "-t", "--no-rc"}], $Failed];
		If[!MatchQ[process, _ProcessObject], rejected["SingularStartFailed", "The Singular process could not be started.", <|"Executable" -> executable|>]];
		$sessions[id] = <|"Process" -> process, "Directory" -> directory, "Status" -> "Ready", "Objects" -> <||>,
			"Executable" -> executable, "TimeConstraint" -> seconds|>;
		Quiet@Check[WriteLine[process, "option(noloadLib); option(noprompt); int slinkRequestDone; int slinkRetain;"], rejected["SingularStartFailed", "The interpreter did not start."]];
		(* An explicit link type keeps Windows drive letters and Unix paths containing colons literal. *)
		greeting = checked@runRequest[session,
			Function[path, "execute(read(" <> nativeQuote["ASCII:r " <> nativeFileName[bridge]] <> "));\nwrite(\":w \"+" <> nativeQuote[path] <>
				",\"SingularLink\"+slinkNewline+string(system(\"version\")));"],
			seconds, "Discard", readGreeting];
		setRecord[id, "Version", greeting["Version"]];
		setRecord[id, "WireFormat", greeting["WireFormat"]];
		keep = True;
		session,
		If[!keep,
			If[KeyExistsQ[$sessions,id], stopSession[id,"Closed"],
				If[MatchQ[process,_ProcessObject], finishProcess[process]];
				If[StringQ[directory] && DirectoryQ[directory], Quiet[DeleteDirectory[directory, DeleteContents -> True]]]]]
	]
]
StartSingularSession[___] := invalidArguments[StartSingularSession]

(SingularSession[id_String])[property_String] := Switch[property,
	"Properties", {"Status", "Version", "Executable", "TimeConstraint"},
	"Status", sessionStatus[id],
	"Version" | "Executable" | "TimeConstraint", Lookup[sessionRecord[id], property, Missing["Closed"]],
	_, Missing["UnknownProperty", property]
]
SingularSession /: DeleteObject[SingularSession[id_String]] := If[sessionStatus[id] === "Busy",
	linkFailure["SingularSessionBusy", "A request is using the session."], stopSession[id, "Closed"]]
SingularSession /: MakeBoxes[session : SingularSession[id_String], form : (StandardForm | TraditionalForm)] :=
	With[{box = ToBoxes[Lookup[sessionRecord[id], "Status", "Closed"], form]},
		InterpretationBox[RowBox[{"SingularSession","[",box,"]"}], session]]

presentResult[value_, logs_Association, output_String] := Switch[output,
	"Capture", Prepend[logs, "Result" -> value],
	"Print", Scan[If[# =!= "", WriteString[$Output, #]] &, Values[logs]]; value,
	"Discard", value]

readGreeting[text_String] := First[StringCases[text,
	StartOfString ~~ "SingularLink" ~~ inner : ("\r\n" | "\n") ~~ v : DigitCharacter.. ~~ outer : ("\r\n" | "\n") ~~ EndOfString :>
		<|"Version" -> FromDigits[v], "WireFormat" -> {inner, outer}|>],
	transportFailure["SingularProtocolError", "The executable did not report a valid Singular version."]]

parseWire[path_String, format_] := Module[{text = readUTF8[path], payload},
	If[!StringQ[text], Return[transportFailure["SingularProtocolError", "The native result is unreadable."]]];
	If[format === None, Return[text]];
	If[!StringEndsQ[text, Last[format]],
		Return[transportFailure["SingularProtocolError", "The native result is incomplete."]]];
	payload = StringDrop[text, -StringLength[Last[format]]];
	If[First[format] === "\r\n", StringReplace[payload, "\r\n" -> "\n"], payload]
]

runRequest[session_SingularSession, build_Function, time_, output_, decoder_] := rejecting@Module[
	{id = sessionID[session], record, seconds, source, path, program, logs, result, state, completed = False},
	state = sessionStatus[id];
	If[state =!= "Ready", rejected[If[state === "Busy", "SingularSessionBusy", "SingularSessionClosed"],
		"The session is unavailable.", <|"Status" -> state|>]];
	record = sessionRecord[id];
	seconds = Replace[time, Automatic -> record["TimeConstraint"]];
	If[!validTimeQ[seconds] || !MemberQ[{"Print","Discard","Capture"},output],
		rejected["SingularInvalidOption", "Check TimeConstraint and the output option."]];
	source = FileNameJoin[{record["Directory"], CreateUUID[] <> ".sing"}];
	path = source <> ".reply";
	program = build[nativeFileName[path]];
	WithCleanup[
		setRecord[id, "Status", "Busy"];
		result = CheckAbort[
			rejecting[
				logs = checked@rawExchange[record, program, seconds, source];
				presentResult[If[decoder === None, Null, checked@decoder[checked@parseWire[path, Lookup[record, "WireFormat", None]]]], logs, output]
			],
			stopSession[id, "Stopped"]; Abort[]
		];
		If[FailureQ[result] && TrueQ[Lookup[result[[2]], "SessionStopped", False]], stopSession[id, "Stopped"]];
		completed = True;
		result,
		Scan[If[FileExistsQ[#], Quiet@DeleteFile[#]] &, {source,path}];
		If[Lookup[sessionRecord[id], "Status"] === "Busy",
			If[completed, setRecord[id, "Status", "Ready"], stopSession[id, "Stopped"]]]
	]
]
