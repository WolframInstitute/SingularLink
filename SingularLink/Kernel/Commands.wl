(* ::Package:: *)
PackageExported[{SingularExecute, SingularEvaluate, SingularCall, SingularLoadLibrary, SingularPart,
	SingularPolynomialRing, SingularSetRing, SingularPolynomial, SingularPolynomialRules}];

SingularExecute::usage = "SingularExecute[session, source] runs trusted Singular statements at top level and returns Null. Use \"Output\" -> \"Capture\" to collect printed output and diagnostics.";
SingularEvaluate::usage = "SingularEvaluate[session, expression] evaluates a trusted Singular expression. Exact scalars and integer arrays are copied. Other types remain in the interpreter as SingularObject handles.";
SingularCall::usage = "SingularCall[session, name, args...] invokes a Singular function or loaded library procedure with Wolfram data and retained objects.";
SingularLoadLibrary::usage = "SingularLoadLibrary[session, file] loads a Singular library from its search path or an explicit file path.";
SingularPart::usage = "SingularPart[object, i, j, ...] extracts successive one-based indices. SingularPart[object, {row, column}] indexes a matrix in one step.";
SingularPolynomialRing::usage = "SingularPolynomialRing[session, characteristic, names, order] creates and activates a polynomial ring over the rationals (0) or a prime field. The default monomial order is \"dp\".";
SingularSetRing::usage = "SingularSetRing[object] activates a retained ring or the ring containing a retained object.";
SingularPolynomial::usage = "SingularPolynomial[session, rules] constructs a polynomial from exponent-vector -> coefficient rules in the active ring.";
SingularPolynomialRules::usage = "SingularPolynomialRules[poly] gives sparse exponent-vector -> coefficient rules over the rationals or a prime field, in native monomial order. Prime-field coefficients use least nonnegative residues.";

Options[SingularExecute] = {TimeConstraint -> Automatic, "Output" -> "Print"};
Options[SingularEvaluate] = Join[Options[SingularExecute], {"ReturnType" -> Automatic}];
Options[SingularCall] = Options[SingularEvaluate];
Options[SingularPart] = Options[SingularEvaluate];
Options[SingularLoadLibrary] = Options[SingularExecute];
Options[SingularPolynomialRing] = {TimeConstraint -> Automatic};
Options[SingularSetRing] = Options[SingularPolynomialRing];
Options[SingularPolynomial] = Options[SingularPolynomialRing];
Options[SingularPolynomialRules] = Options[SingularPolynomialRing];

identifierQ[name_String] := StringMatchQ[name, RegularExpression["[A-Za-z][A-Za-z0-9_]*"]]
callableQ[name_String] := StringMatchQ[name, RegularExpression["[A-Za-z][A-Za-z0-9_]*(::[A-Za-z][A-Za-z0-9_]*)*"]]
declaration[value_String] := Function[name,"def " <> name <> "=(\n" <> value <> "\n);"]

expressionResult[session_SingularSession, source_String, guards_List, "Void", seconds_, output_] :=
	runRequest[session,Function[path,guarded[source <> ";\nwrite(\":w \"+" <> nativeQuote[path] <>
		",\"none\"+slinkNewline+\"void\"+slinkNewline);", guards,path]],seconds,output,
		Function[wire,decodeWire[session,"",wire]]]
expressionResult[session_SingularSession, source_String, guards_List, mode_, seconds_, output_] :=
	evaluateNative[session,declaration[source],guards,mode,seconds,output]

SingularExecute[session_SingularSession, source_String, opts : OptionsPattern[]] := rejecting[
	checkOptions[SingularExecute,{opts}]; checkSource[source];
	runRequest[session, Function[path,source],OptionValue[TimeConstraint],OptionValue["Output"],None]]
SingularExecute[___] := invalidArguments[SingularExecute]

SingularEvaluate[session_SingularSession, source_String, opts : OptionsPattern[]] := rejecting[
	checkOptions[SingularEvaluate,{opts}]; checkSource[source];
	expressionResult[session,source,{},OptionValue["ReturnType"],OptionValue[TimeConstraint],OptionValue["Output"]]]
SingularEvaluate[___] := invalidArguments[SingularEvaluate]

(* OptionsPattern also matches {} and {{}}. Keep those as native list arguments. *)
callOptionQ[value_] := OptionQ[value] && !FreeQ[value, _Rule | _RuleDelayed]
SingularCall[session_SingularSession, name_String, args : Longest[Except[_?callOptionQ]...], opts : OptionsPattern[]] := rejecting@Module[
	{arguments, expression},
	checkOptions[SingularCall,{opts}];
	If[!callableQ[name], rejected["SingularInvalidName","Use a native function name, optionally qualified by its package."]];
	arguments = encodedArgument[session,#]& /@ {args};
	expression = name <> "(" <> StringRiffle[First /@ arguments,","] <> ")";
	expressionResult[session, expression, Flatten[Last /@ arguments],
		OptionValue["ReturnType"],OptionValue[TimeConstraint],OptionValue["Output"]]
]
SingularCall[___] := invalidArguments[SingularCall]

SingularLoadLibrary[session_SingularSession, file_String, opts : OptionsPattern[]] := rejecting[
	checkOptions[SingularLoadLibrary,{opts}];
	SingularExecute[session,"LIB " <> nativeQuote[nativeFileName[file]] <> ";",opts]]
SingularLoadLibrary[___] := invalidArguments[SingularLoadLibrary]

indexQ[i_] := MatchQ[i, _Integer?Positive | {_Integer?Positive,_Integer?Positive}]
indexCode[i_Integer] := "[" <> IntegerString[i] <> "]"
indexCode[{row_Integer,column_Integer}] := "[" <> IntegerString[row] <> "," <> IntegerString[column] <> "]"

SingularPart[object : SingularObject[id_String,_String], indices : (_?indexQ).., opts : OptionsPattern[]] := rejecting@Module[
	{session=SingularSession[id], argument},
	checkOptions[SingularPart,{opts}];
	argument = objectArgument[session,object];
	evaluateNative[session,Function[name, declaration[First[argument] <> StringJoin[indexCode /@ {indices}]][name] <>
		"\nif(typeof(" <> name <> ")==\"none\"){ERROR(\"The requested element is unassigned.\");}"],Last[argument],
		OptionValue["ReturnType"],OptionValue[TimeConstraint],OptionValue["Output"]]
]
SingularPart[___] := invalidArguments[SingularPart]

SingularPolynomialRing[session_SingularSession, characteristic_Integer, names : {__String}, order_String : "dp", opts : OptionsPattern[]] := rejecting[
	checkOptions[SingularPolynomialRing,{opts}];
	If[!(characteristic === 0 || (0 < characteristic <= 2^31 - 1 && PrimeQ[characteristic])) ||
		!DuplicateFreeQ[names] || !AllTrue[names,identifierQ] || !identifierQ[order],
		rejected["SingularInvalidRing", "Supply characteristic zero or a prime at most 2147483647, distinct variable names and a simple monomial order."]];
	evaluateNative[session,Function[name, "ring " <> name <> "=" <> IntegerString[characteristic] <> ",(" <>
		StringRiffle[names,","] <> ")," <> order <> ";"], {}, "Object",OptionValue[TimeConstraint],"Discard"]]
SingularPolynomialRing[___] := invalidArguments[SingularPolynomialRing]

SingularSetRing[object : SingularObject[id_String,name_String], opts : OptionsPattern[]] := rejecting@Module[{entry, target, session = SingularSession[id]},
	checkOptions[SingularSetRing,{opts}]; objectArgument[session,object]; entry=objectInfo[id,name];
	target = Which[MemberQ[{"ring","qring"},entry["Type"]], name, TrueQ[entry["Scoped"]], "slr" <> StringDrop[name,3],
		True,rejected["SingularObjectHasNoRing","This value has no owning polynomial ring."]];
	runRequest[session,Function[path,"setring " <> target <> ";"],OptionValue[TimeConstraint],"Discard",None]]
SingularSetRing[___] := invalidArguments[SingularSetRing]

termCode[Rule[powers_List, coefficient_]] := Module[{factors, scalar},
	scalar = numberLiteral[Numerator[coefficient]];
	If[!IntegerQ[coefficient], scalar = "(" <> scalar <> "/" <> numberLiteral[Denominator[coefficient]] <> ")"];
	factors = MapIndexed[If[#1 === 0, Nothing, "var(" <> IntegerString[First[#2]] <> ")^" <> IntegerString[#1]]&, powers];
	StringRiffle[Prepend[factors,scalar], "*"]
]

SingularPolynomial[session_SingularSession, rules_List, opts : OptionsPattern[]] := rejecting@Module[{width, denominators, check, expression},
	checkOptions[SingularPolynomial,{opts}];
	If[!MatchQ[rules,{Rule[{__Integer?NonNegative}, _Integer | _Rational]...}] || Length[DeleteDuplicates[Length[First[#]]& /@ rules]] > 1,
		rejected["SingularInvalidPolynomial", "Use equal-length vectors of nonnegative exponents and exact rational or integer coefficients."]];
	width = If[rules === {},None,Length[First[First[rules]]]];
	denominators = DeleteDuplicates[Cases[rules, Rule[_, c_Rational] :> Denominator[c]]];
	(* QQ and prime fields already reject division by zero. Other coefficient rings can truncate division. *)
	check = If[denominators === {}, "", "if(slinkGroundCharacteristic()<0){slinkCheckDenominators(list(" <>
		StringRiffle[IntegerString /@ denominators,","] <> "));}\n"];
	expression = If[rules === {}, "0", StringRiffle[termCode /@ rules,"+"]];
	evaluateNative[session,Function[name,check <> "poly " <> name <> "=" <> expression <> ";"],{},"Object",OptionValue[TimeConstraint],"Discard",width]]
SingularPolynomial[___] := invalidArguments[SingularPolynomial]

SingularPolynomialRules[object : SingularObject[_String,_String], opts : OptionsPattern[]] := rejecting[
	checkOptions[SingularPolynomialRules,{opts}];
	readObject[object,"Rules",OptionValue[TimeConstraint]]]
SingularPolynomialRules[___] := invalidArguments[SingularPolynomialRules]
