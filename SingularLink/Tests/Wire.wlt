(* The Cygwin and Wolfram processes can use different line endings.
   Generate both native conventions and preserve actual CR, LF and CRLF data. *)
wireHandshake[inner_,outer_] := WolframInstitute`SingularLink`Session`Private`readGreeting["SingularLink"<>inner<>"44105"<>outer];
VerificationTest[
	Table[wireHandshake[inner,outer],{inner,{"\n","\r\n"}},{outer,{"\n","\r\n"}}],
	Table[<|"Version"->44105,"WireFormat"->{inner,outer}|>,{inner,{"\n","\r\n"}},{outer,{"\n","\r\n"}}],
	TestID->"negotiate-lf-and-crlf-independently"]
VerificationTest[AllTrue[{"","SingularLink\n42x\n","SingularLink\n44105","unrelated\n1\n"},FailureQ[WolframInstitute`SingularLink`Session`Private`readGreeting[#]]&],
	True,TestID->"reject-truncated-or-foreign-greeting"]
VerificationTest[Module[{file=CreateTemporary[],payload,stream,read,inner,outer},
	payload="string\ntext\n"<>"a\r\nb\r\n\nλ\r";
	WithCleanup[
		And @@ Flatten[Table[
			stream=OpenWrite[file,BinaryFormat->True];
			BinaryWrite[stream,ToCharacterCode[StringReplace[payload,"\n"->inner]<>outer,"UTF-8"],"Byte"]; Close[stream];
			read=WolframInstitute`SingularLink`PackageScope`parseWire[file,{inner,outer}]; read===payload,
			{inner,{"\n","\r\n"}},{outer,{"\n","\r\n"}}]],
		DeleteFile[file]]],True,TestID->"preserve-data-carriage-returns-across-writer-conventions"]
