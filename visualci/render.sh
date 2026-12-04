#!/usr/bin/env bash
# Renders the documents VisualCI compares, with the WeasyPrint installed in the
# current Python. Usage: visualci/render.sh <output dir>
# - samples/:   WeasyPrint's own 8 samples (CourtBouillon/weasyprint-samples, pinned)
# - docspring/: DocSpring's 17 page-designer library designs, each with short and long data
# A document that fails to render leaves no PDF and writes errors/<name>.txt with the
# error, so a crash shows up in the review as a missing PDF plus a new text snapshot.
set -u
out=${1:?output dir}
mkdir -p "$out" && out=$(cd "$out" && pwd)
here=$(cd "$(dirname "$0")" && pwd)
samples_commit=6dc675b05a5cba59576dfaa8881ea6ccdccb13cc
export SOURCE_DATE_EPOCH=${SOURCE_DATE_EPOCH:-1700000000}  # fontTools stamps font subsets with the time otherwise
mkdir -p "$out/samples" "$out/docspring" "$out/errors"
failures=0

render() { # name, dir, args...
  local name=$1 dir=$2; shift 2
  if ! (cd "$dir" && python -m weasyprint "$@" 2> "$out/errors/$name.log"); then
    failures=$((failures + 1))
    { echo "$name failed to render:"; grep -E '^[A-Za-z]+(Error|Exception)' "$out/errors/$name.log" | tail -1; } > "$out/errors/$name.txt"
    echo "::error::$name failed: $(cat "$out/errors/$name.txt")"
  fi
  rm -f "$out/errors/$name.log"
}

if [ ! -d "$here/.samples" ]; then
  git clone -q https://github.com/CourtBouillon/weasyprint-samples.git "$here/.samples"
  git -C "$here/.samples" checkout -q "$samples_commit"
fi
s=$here/.samples
render book-classical "$s" book/book.html -s book/book-classical.css "$out/samples/book-classical.pdf"
render book-fancy "$s" book/book.html -s book/book.css "$out/samples/book-fancy.pdf"
for doc in invoice letter report ticket; do render "$doc" "$s" "$doc/$doc.html" "$out/samples/$doc.pdf"; done
render poster "$s" poster/poster.html -s poster/poster.css "$out/samples/poster.pdf"
render flyer "$s" poster/poster.html -s poster/flyer.css "$out/samples/flyer.pdf"

for dir in "$here"/docspring-designs/[0-9]*/; do
  design=$(basename "$dir")
  forms=(); case $design in 07-*|14-*|16-*) forms=(--pdf-forms);; esac
  for data in data data-long; do
    render "$design-$data" "$dir" "${forms[@]}" "$data.html" "$out/docspring/$design-$data.pdf"
  done
done

rmdir "$out/errors" 2>/dev/null || true
echo "$failures document(s) failed to render"
exit $(( failures > 0 ))
