# Agent instructions

This file provides guidance to Claude Code (claude.ai/code) and other agents
when working in this repository.

## What this is

Eunoia.jl is the Julia binding for [eunoia](https://github.com/jolars/eunoia), a
Rust library for area-proportional **Euler and Venn diagrams**. It is a sister
package to the Python binding [eunoia-py](https://github.com/jolars/eunoia-py)
and R bindings [eulerr](https://github.com/jolars/eulerr).

The package is a thin, typed Julia surface over the `eunoia-capi` cdylib, which
speaks a small JSON-in/JSON-out C ABI (`eunoia_euler`, `eunoia_venn`,
`eunoia_place_labels`, `eunoia_version`, `eunoia_free`). All the real algorithms
(fitting, geometry, region extraction, label placement) live in the Rust core;
this repository only marshals input, calls the ABI, and parses the result into
typed structs — plus a Makie rendering extension.

**The native code is NOT in this repository.** `eunoia-capi` lives in the
[jolars/eunoia](https://github.com/jolars/eunoia) monorepo. The C ABI is the
contract between the two repos; treat it as such. There is no Cargo workspace
here, so the library cannot be built from this checkout (see "The native
library" below).

## Repository layout

  | Path                    | Contents                                                                           |
  | ----------------------- | ---------------------------------------------------------------------------------- |
  | `src/Eunoia.jl`         | Module entry: library loading (`dlopen`), `euler`/`venn`/`version`/`place_labels`. |
  | `src/parse.jl`          | Input parsing (membership lists, inclusive↔exclusive, venn forms).                 |
  | `src/types.jl`          | Typed result model (`EulerFit`/`VennFit`, shapes, `LabelPlacement`) + `Base.show`. |
  | `ext/EunoiaMakieExt.jl` | Makie rendering extension (recipe + `eunoiaplot`). Weakdep-triggered.              |
  | `test/`                 | `runtests.jl` (default), `aqua.jl`, and `test/makie/` (opt-in env).                |
  | `docs/`                 | Documenter.jl site.                                                                |

Source uses 4-space indentation. Package name is `Eunoia` (UpperCamelCase); the
module, `src/Eunoia.jl`, and `Project.toml`'s `name` must all agree.

## The native library

At load time `src/Eunoia.jl` resolves the cdylib in this order:

1. `ENV["EUNOIA_CAPI_LIB"]` — an explicit path to a locally built
   `libeunoia_capi.{so,dylib}` / `eunoia_capi.dll`. **This is the dev path.**
2. The prebuilt `libeunoia_capi` provided by `Eunoia_jll` in the General
   registry.

Because the capi source is in another repo, local development means building it
there and pointing this package at it:

```sh
# in a checkout of jolars/eunoia
cargo build -p eunoia-capi --release
export EUNOIA_CAPI_LIB="$PWD/target/release/libeunoia_capi.so"  # .dylib on macOS
```

`EUNOIA_CAPI_LIB` takes precedence over the JLL library, so it is also how you
test a local Rust ABI change against the Julia surface.

## Commands

```sh
task test    # Pkg.test() in the package environment
task docs    # build the Documenter site locally
```

- **Run the test suite:** `julia --project=. -e 'using Pkg; Pkg.test()'`. The
  default run covers the core API and `Aqua`.
- **Makie extension tests** are opt-in (heavy precompile) and live in the
  dedicated `test/makie/` environment. Run them with `EUNOIA_TEST_MAKIE=true`;
  `runtests.jl` activates `test/makie` and renders headlessly with CairoMakie (a
  software backend, so no display is needed).
- CI (`.github/workflows/CI.yml`) uses the registered `Eunoia_jll` binaries for
  the test matrix (Julia 1.12 and current stable on Linux, macOS, and Windows),
  the Makie tests, and the docs build.

## Releasing and registration

The Rust library, its JLL wrapper, and this Julia package release separately. To
update the native library here:

1. Release the Rust library in jolars/eunoia and update the [Eunoia recipe in
   Yggdrasil](https://github.com/JuliaPackaging/Yggdrasil/tree/master/E/Eunoia).
   Yggdrasil builds and registers the new `Eunoia_jll` version in General.

2. Update the `Eunoia_jll` compatibility bound in `Project.toml` when Eunoia.jl
   requires the new binary version.

To release Eunoia.jl, merge the package changes using Conventional Commits.
Versionary opens a release PR that updates `Project.toml` and `CHANGELOG.md`.
Review and merge that PR.

After CI passes on `main`, the Versionary workflow comments on the release
commit with `@JuliaRegistrator register` and the reviewed notes. After General
accepts the registration, TagBot creates the tag and publishes the GitHub
release with the reviewed notes. Versionary uses
`release-mode: external` to wait for that tag.

To retry a registration request, run the Versionary workflow on `main` with
`retry-registration` enabled. It uses the saved release commit.

## Conventions

- **Commits:** [Conventional Commits](https://www.conventionalcommits.org).
- **Versioning:** [SemVer](https://semver.org), independent of the Rust crate.
- The package must stay loadable without Makie (the extension is a weakdep);
  `eunoiaplot` is a stub in the core that errors until a Makie backend triggers
  the extension.
- American English spelling; the Oxford comma.
