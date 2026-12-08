# Working on SingularLink

Read [the architecture](docs/architecture.md) before changing the transport or native object lifecycle. Use the [Wolfram coding guide](docs/coding-guides/README.md) and the playbooks under [.agent-skills](.agent-skills).

* Keep this paclet independently loadable. Session startup is explicit. Local discovery and package loading must work offline.
* Pass user data through the structured encoder. Native programs and loaded libraries are trusted code running under the user's account.
* Preserve exact values, coefficient domains, matrix dimensions and ring identity. Keep a native handle when an exact conversion is unavailable.
* Kernel formatting must never start a process or evaluate native code. Compose algorithms through the public session API and keep intermediates in Singular.
* Exercise a changed behavior through its public Wolfram entry point, in a fresh kernel. For changes to data transfer, compare at least two Singular releases when available.
* Keep the public reference pages and the mathematical examples executable. Build the notebooks from Markdown with PacletPage.
* Run `make all` before handing off runtime changes. Keep timings, temporary builds and QA traces under `build/`.
