repository = DirectoryName[DirectoryName[$InputFileName]];
paclet = FileNameJoin[{repository, "SingularLink"}];
toolRoot = FileNameJoin[{repository, ".deps"}];
pageTool = FileNameJoin[{toolRoot, "PacletPage"}];
parser = FileNameJoin[{toolRoot, "WolframParser", "Parser"}];
converter = Replace[Environment["SINGULARLINK_DOC_CONVERTER"],
	Except[_String?(StringLength[#] > 0 &)] :> FileNameJoin[{toolRoot, "MarkdownToNotebook", "MarkdownToNotebook.wl"}]];
If[!AllTrue[{pageTool, parser}, DirectoryQ] || !FileExistsQ[converter], Print["Run make deps to fetch the documentation tools."]; Exit[1]];
Scan[PacletDirectoryLoad, {paclet, parser, pageTool}];
Needs["Wolfram`Parser`"];
Needs["WolframInstitute`PacletPage`"];
