---
name: wolfram-link-docs
description: Write and run Wolfram reference pages, guides and tutorials for SingularLink.
---

# Author executable documentation

Use `docs/en/ReferencePages/Symbols` for one page per public symbol. Document actual signatures, option defaults, failure behavior and result types. Use the flat URI `WolframInstitute/SingularLink/ref/SymbolName`. Link the symbol from its guide and supply related pages in the front matter.

Start each reference example in a fresh session. Give short, ordinary Wolfram inputs and use the defaults unless an option is the subject of the example. Release the session after the example. Tutorials can carry one session through a calculation. Give the reader an exact, reproducible result, such as an ideal-membership test. Preserve native values until the example actually needs their coefficients.

Run `make docs`, inspect the evaluated Output cells, and check the sample independently. Markdown is the source for the generated notebooks.

Adapted from the MathlibLink Wolfram symbol-page, guide-page and example-style skills. The original MIT license is in the parent directory.
