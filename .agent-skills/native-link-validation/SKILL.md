---
name: native-link-validation
description: Validate SingularLink changes with a real interpreter, a mathematical oracle, lifecycle tests and an isolated installed paclet.
---

# Validate the public link

1. Reproduce the computation in a fresh Singular process. Identify the coefficient field, monomial order, native type and expected mathematical invariant. The ordering and choice of ideal generators can vary.
2. Run the Wolfram expression against the real executable. For ideals, reduce each generating set against a standard basis of the other. For rational polynomials, compare exact coefficient rules with an independent Wolfram calculation.
3. Check missing executables, native diagnostics, strict timeouts, early process exit, retries with a new session, stale handles and two sessions in parallel. On ring changes, use identical variable names and genuinely different coefficient domains.
4. Exercise Unicode, empty and large data, negative and arbitrary-precision integers, and shapes that could be lost in conversion. An unsupported native value needs a usable handle or a specific failure.
5. Run `make test` and `make test-singular`. Use `SINGULARLINK_EXECUTABLE` to repeat live suites against another installation. Record the actual kernel and native version for each run.
6. Run `make build check-archive`. Evaluate one documented example by hand from that archive. Keep the installation in a disposable repository. Avoid changing a developer's default paclets.
