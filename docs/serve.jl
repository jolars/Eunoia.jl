# Live preview of the documentation. Watches docs/src/ (and Eunoia's
# docstrings), re-runs docs/make.jl on every change, and live-reloads the
# browser — the Documenter equivalent of a Quarto/pkgdown preview.
#
# Run from the repository root:
#
#     julia --project=docs docs/serve.jl
#
# then open the printed http://localhost:8000 URL.

using LiveServer

servedocs()
