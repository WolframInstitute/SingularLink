# Native session and value ownership

Calling `StartSingularSession[]` starts the Singular executable packaged for the current system with terminal handling and startup files disabled. The bootstrap disables library banners and checks the interpreter's native version code. Standard error remains separate from normal output. Loading the paclet only registers Wolfram symbols.

## A request

One kernel session owns one local process. A request occupies that session until Singular finishes. The link submits UTF-8 source through a unique private file. Singular runs it at interpreter level so that definitions, libraries, rings and options persist. A completion flag and random response marker delimit the request. A separate file carries the typed result. The kernel drains both output pipes while Singular runs. Native text never passes through Wolfram's expression parser.

A language error returns its diagnostics. Completed statements retain Singular's ordinary side effects. A timeout, interruption, process exit or malformed reply invalidates the session and its handles. Temporary request and result files are removed after the exchange. Explicitly close long-lived sessions with `DeleteObject`.

## Native values

`SingularCall` encodes strings as data, validates callable names and checks object ownership before using native identifiers. Raw expressions and library files have the permissions of the interpreter. Native code must leave the bridge's internal `slink` variables and its generated object bindings alone.

Retained values get unique interpreter symbols. A ring-dependent value also gets a ring alias and a marker local to that ring. This distinguishes ring identity even when two rings use the same variables, characteristic and order. `SingularSetRing` explicitly activates the ring. Releasing a value in an inactive ring uses a native procedure whose ring change is local to the procedure.

Integers, rational-field numbers, strings and standard integer arrays have exact Wolfram representations. A zero-row matrix stays native because an empty Wolfram list loses its column count. Native list, polynomial, ideal, resolution, map and module objects retain their algebraic structure. Sparse polynomial rules encode exponents and coefficients separately. Over a prime field the exported integer is the least nonnegative representative. Coefficients in algebraic or parameter fields stay in the native ring.

The executable provides the available commands, libraries and optional modules. The platform paclet includes the interpreter, standard library files and finite-field tables. A program selected with `"Executable"` or `SINGULARLINK_EXECUTABLE` takes precedence. Use Singular's manual and the documentation of each loaded library to determine its mathematical domain. [Singular documentation](https://www.singular.uni-kl.de/web/) · [Primary decomposition library](https://www.singular.uni-kl.de/web/lib/primdec.html)
