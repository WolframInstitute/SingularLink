(* ::Package:: *)
PackageExported[{SingularObject}];
PackageScoped[{newName, encodedArgument, numberLiteral, objectArgument, evaluateNative, guarded, decodeWire, readObject, checkReturnType}];

SingularObject::usage = "SingularObject[sessionID, name] represents a retained native value. object[\"Type\"] gives its Singular type, object[\"String\"] gives its native text and Normal[object] requests a lossless copy. DeleteObject[object] releases it.";
newName[] := "slv" <> StringDelete[CreateUUID[], "-"]

exactInteger[text_String] := If[StringMatchQ[text, RegularExpression["-?[0-9]+"]],
	If[StringStartsQ[text,"-"], -FromDigits[StringDrop[text,1]], FromDigits[text]],
	malformed[]]
exactRational[text_String] := Module[{parts},
	If[!StringMatchQ[text, RegularExpression["-?[0-9]+(/[1-9][0-9]*)?"]], malformed[]];
	parts = exactInteger /@ StringSplit[text,"/"]; First[parts]/If[Length[parts] === 2, Last[parts], 1]]
integerVector[text_String] := If[StringTrim[text] === "", {}, exactInteger /@ (StringTrim /@ StringSplit[text,",",All])]
malformed[] := checked@transportFailure["SingularProtocolError", "Singular returned malformed typed data."]

matrixData[text_String] := Module[{lines, dimensions, entries, numbers, stream},
	lines = StringSplit[text, "\n", 2]; If[lines === {}, malformed[]];
	dimensions = integerVector[First[lines]];
	numbers = StringTrim[StringReplace[If[Length[lines] == 2, Last[lines], ""], "," -> " "]];
	If[!StringMatchQ[numbers, RegularExpression["(?:-?[0-9]+(?:\\s+-?[0-9]+)*)?"]], malformed[]];
	entries = If[numbers === "", {}, WithCleanup[stream = StringToStream[numbers], ReadList[stream, Number], Close[stream]]];
	If[!MatchQ[dimensions, {_Integer?NonNegative,_Integer?NonNegative}] || Times @@ dimensions =!= Length[entries], malformed[]];
	If[Last[dimensions] === 0, ConstantArray[{},First[dimensions]], Partition[entries, Last[dimensions]]]
]

termRules[text_String] := Module[{lines = StringSplit[text,"\n"], characteristic, rule},
	If[lines === {}, malformed[]]; characteristic = exactInteger[StringTrim[First[lines]]];
	rule[line_] := Module[{parts = StringSplit[StringTrim[line],":"], coefficient},
		If[Length[parts] =!= 2, malformed[]]; coefficient = exactRational[Last[parts]];
		integerVector[First[parts]] -> If[characteristic === 0, coefficient, Mod[coefficient,characteristic]]];
	rule /@ Rest[lines]
]

decodeWire[session_SingularSession, name_String, wire_String] := Module[{breaks, kind, format, data, id = sessionID[session]},
	breaks = StringPosition[wire, "\n", 2]; If[Length[breaks] =!= 2, malformed[]];
	kind = StringTrim[StringTake[wire, First[breaks][[1]]-1]];
	format = StringTrim[StringTake[wire, {First[breaks][[2]]+1, Last[breaks][[1]]-1}]];
	data = StringDrop[wire, Last[breaks][[2]]];
	Switch[format,
		"void", Null, "text", data, "integer", exactInteger[data], "rational", exactRational[data],
		"vector", integerVector[data], "matrix", matrixData[data], "rules", termRules[data],
		"handle" | "scoped",
			registerObject[id, name, <|"Type" -> kind, "Scoped" -> (format === "scoped")|>]; SingularObject[id,name],
		"wrongring", rejected["SingularRingMismatch", "Activate the object's ring with SingularSetRing before using it."],
		"dimension", rejected["SingularPolynomialDimension", "The exponent vectors must match the number of variables in the active ring."],
		"unavailable", rejected["SingularConversionUnavailable", "This native type or coefficient domain has no supported lossless copy.", <|"Type" -> kind|>],
		_, malformed[]
	]
]

objectArgument[session_SingularSession, SingularObject[id_String, name_String]] := Module[{entry},
	If[sessionID[session] =!= id, rejected["SingularSessionMismatch", "The object belongs to a different Singular session."]];
	entry = objectInfo[id,name];
	If[!AssociationQ[entry], rejected["SingularObjectUnavailable", "This Singular object has been released or its session has ended."]];
	{name, If[TrueQ[entry["Scoped"]], {"defined(slm" <> StringDrop[name,3] <> ")"}, {}]}
]
objectArgument[_, _] := rejected["SingularObjectUnavailable", "The Singular object is invalid."]

numberLiteral[integer_Integer] := "number(" <> ToString[integer,InputForm] <> ")"
encodedArgument[_, integer_Integer] := {ToString[integer,InputForm], {}}
encodedArgument[_, rational_Rational] := {"slinkRational(" <> numberLiteral[Numerator[rational]] <> "," <> numberLiteral[Denominator[rational]] <> ")", {}}
encodedArgument[_, text_String] := {nativeQuote[text], {}}
encodedArgument[session_SingularSession, object_SingularObject] := objectArgument[session,object]
encodedArgument[session_SingularSession, list_List] := Module[{items = encodedArgument[session,#]& /@ list},
	{"list(" <> StringRiffle[First /@ items,","] <> ")", Flatten[Last /@ items]}]
encodedArgument[_, _] := rejected["SingularInvalidArgument", "Use exact integers, rationals, strings, lists or objects from this session."]

checkReturnType[mode_] := If[!MemberQ[{Automatic,"Object","String","Copy"},mode],
	rejected["SingularInvalidOption", "This operation does not support the requested ReturnType."]]

guarded[body_String, {}, _String] := body
guarded[body_String, guards_List, path_String] :=
	"if (" <> StringRiffle[DeleteDuplicates[guards]," && "] <> ") {\n" <> body <> "\n} else {\n" <>
	"write(\":w \"+" <> nativeQuote[path] <> ",\"guard\"+slinkNewline+\"wrongring\"+slinkNewline);\n}"

withDimension[None, _String, body_String] := body
withDimension[width_Integer, path_String, body_String] :=
	"if(nvars(basering)==" <> IntegerString[width] <> "){\n" <> body <> "\n}else{write(\":w \"+" <> nativeQuote[path] <>
		",\"guard\"+slinkNewline+\"dimension\"+slinkNewline);}"

evaluateNative[session_SingularSession, declaration_Function, guards_List, mode_, seconds_, output_, width_ : None] := Module[{name = newName[], suffix, result},
	checkReturnType[mode]; suffix = StringDrop[name,3];
	result = runRequest[session, Function[path, guarded[withDimension[width,path,
		declaration[name] <> "\nslinkRetain=slinkFormat(" <> name <> "," <> nativeQuote[Replace[mode,Automatic->"Automatic"]] <> "," <> nativeQuote[path] <> ");" <>
		"\nif(slinkRetain==2){def slr" <> suffix <> "=basering;poly slm" <> suffix <> "=0;}" <>
		"\nif(slinkRetain==0){kill " <> name <> ";}"], guards,path]], seconds,output,
		Function[wire, decodeWire[session,name,wire]]];
	(* A failing native declaration can leave a binding even when it reports an error. *)
	If[MatchQ[result,Failure["SingularEvaluationError",_Association]],
		checked@runRequest[session, Function[path,
			"if(defined(slr" <> suffix <> ")){slinkRelease(slr" <> suffix <> "," <> nativeQuote[name] <> "," <>
				nativeQuote["slm" <> suffix] <> ");kill slr" <> suffix <> ";}" <>
			"\nif(defined(" <> name <> ")){kill " <> name <> ";}"],seconds,"Discard",None]];
	result
]

readObject[object : SingularObject[id_String, name_String], mode_String, seconds_ : Automatic] := rejecting@Module[
	{session=SingularSession[id], argument, native},
	argument = objectArgument[session,object];
	If[mode === "Rules" && object["Type"] =!= "poly",
		rejected["SingularInvalidPolynomial","Supply a retained Singular polynomial."]];
	native[path_] := If[mode === "Rules", "slinkRules(" <> name <> "," <> nativeQuote[path] <> ");",
		"slinkRetain=slinkFormat(" <> name <> "," <> nativeQuote[mode] <> "," <> nativeQuote[path] <> ");"];
	runRequest[session, Function[path, guarded[native[path], Last[argument],path]], seconds,"Discard",
		Function[wire,decodeWire[session,name,wire]]]
]

(SingularObject[id_String, name_String])[property_String] := Switch[property,
	"Properties", {"Session","Type","String","Properties"},
	"Session", SingularSession[id],
	"Type", Lookup[Replace[objectInfo[id,name], _Missing -> <||>],"Type",Missing["Released"]],
	"String", readObject[SingularObject[id,name],"String"],
	_, Missing["UnknownProperty",property]]
SingularObject /: Normal[object_SingularObject] := readObject[object,"Copy"]
SingularObject /: DeleteObject[SingularObject[id_String, name_String]] := rejecting@Module[
	{entry = objectInfo[id,name], suffix, code},
	If[AssociationQ[entry],
		suffix = StringDrop[name,3];
		code = If[TrueQ[entry["Scoped"]],
			"slinkRelease(slr" <> suffix <> "," <> nativeQuote[name] <> "," <> nativeQuote["slm"<>suffix] <> ");kill slr" <> suffix <> ";",
			"if(defined(" <> name <> ")){kill " <> name <> ";}"];
		checked@runRequest[SingularSession[id], Function[path,code],Automatic,"Discard",None];
		forgetObject[id,name]];
	Null
]
SingularObject /: MakeBoxes[object : SingularObject[id_String,name_String], form : (StandardForm | TraditionalForm)] :=
	With[{box = ToBoxes[object["Type"],form]}, InterpretationBox[RowBox[{"SingularObject","[",box,"]"}],object]]
