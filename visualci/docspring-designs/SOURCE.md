# DocSpring page designer library designs as standalone HTML

The 17 form library designs (`spec/fixtures/page_designer/library/` in the docspring repo, main at 1ce42539c9),
rendered on 4 Dec 2026 by the real pipeline up to the point where the HTML goes to ironpress: `PageDesigner::Compiler`,
Liquid in LiquidSandbox, `HTMLBoxes.clean`, `Pictures` and `ShrinkToFit.prepare`, through `ProcessPageDesignerSubmissionJob`
with ironpress stubbed out. That's the same setup as `spec/pdf_integration/page_design_library_spec.rb`, on a local test
database with the fixtures only.

Each `<design>/` folder holds:

- `data.html`: the design with `data.json`. `data-long.html`: the design with `data-long.json` (long values, many rows,
  empty optional values), which runs most designs onto several pages.
- `fonts/`: the font files the render uses, with their licences (OFL or Apache), loaded by `@font-face` with
  relative `url("fonts/...")`. ironpress registers these files by name (`src: local("ds-roboto-bold")`), and those rules
  have been rewritten to point at the files. Rules for typefaces the render doesn't use were dropped (the compiler
  registers every typed signature face). Liberation Sans and Serif, which ironpress has built in and the CSS names as
  the fallback, get `@font-face` rules of their own. They're the copies in the repo's `fonts/`.
- `assets/`: the design's uploaded images. The HTML doesn't load them: every picture (logos, QR codes, barcodes,
  charts) is already a `data:` URL in the HTML, just as ironpress receives it.
- `shrink-boxes.json`: see "Text that shrinks to fit" below.

Run `weasyprint data.html out.pdf` in a design's folder. Add `--pdf-forms` for 07, 14 and 16, so their form fields
stay fillable, as they do in ironpress's PDFs. The expected ironpress output is in the repo:
`spec/fixtures/expected_images/page_design_library_<design>_<data|data-long>_expected.page_<n>.live.ci.png`. Expected page counts:
01 1/4, 02 1/1, 03 1/1, 04 1/3, 05 1/3, 06 1/1, 07 1/3, 08 2/4, 09 1/1, 10 1/1, 11 1/2, 12 1/2, 13 1/2, 14 1/3,
15 1/1, 16 1/1, 17 1/3 (data / data-long).

## Text that shrinks to fit (not CSS)

Some text boxes shrink their font until the text fits the box. 02 has one, 03 four, 06 one, 09 three, 10 one and 15
three. ironpress doesn't do this itself: `ironpress-render` finds each box's size first with probe renders. It
renders the box's content alone on a page the size of the box, bisects between the smallest size and the starting
size, and keeps the largest size that fits on one page. In this HTML those boxes keep their **starting** size (the
`font-size` on `div[data-ds-shrink]`, with every size inside written in `em`). With long text they overflow, or get
clipped by `overflow: hidden`, where DocSpring's PDF would shrink them. `shrink-boxes.json` gives each box's `min`,
`base`, `width` and `height` (pt), in document order, if you want to fit them in WeasyPrint the same way.

## CSS the documents rely on

Nothing here is ironpress-only syntax: there are no vendor prefixes and no custom properties. It's standard CSS that
print engines support unevenly. These are the parts worth checking in WeasyPrint:

| Feature | Where | Use |
| --- | --- | --- |
| `@page { size; margin }` with `@top-center { content: element(dsHeader) }` / `@bottom-center { content: element(dsFooter) }`, and `position: running(dsHeader \| dsFooter)` | 01, 05, 07, 08, 11, 12, 13, 14, 16, 17 | Repeating header and footer (CSS GCPM running elements). |
| `counter(page)` and `counter(pages)` in `::before` on `.ds-page-number-*` spans inside the running header or footer | 01, 05, 07, 08, 12, 13, 14, 16, 17 | "Page 1 of 3". They only work because the span sits in a running element laid out in a margin box. |
| `display: grid` with `grid-template-columns`, `grid-row` / `grid-column`, `align-self` / `justify-self`, `row-gap` / `column-gap` | every design (about 500 uses) | Each section's layout. The heaviest dependency. |
| `display: flex` (`align-items`, `justify-content`, `flex-direction`) | every design except 10 | Vertical alignment inside boxes, header and footer rows. |
| `break-inside: avoid` (on rows and blocks), `break-after: avoid` and `break-after: page` | the multi-page designs | Keeps a table's header with its first rows and blocks whole across pages. |
| `position: absolute` inside fixed-size `overflow: hidden` boxes | every design | The page's boxes at exact positions. |
| `position: fixed` with an SVG `background-image` (`background-size: 100% 100%`) | 07 (data), 01 (data-long) | A watermark on every page. The SVG's `<text>` names `font-family="Roboto"`: check which font WeasyPrint's SVG renderer uses for it. |
| `object-fit` / `object-position` on `<img>` | every design except 08 and 14 | Logos and photos fitted to their boxes. |
| `columns` with `column-rule` | 17 | Multi-column text. |
| `white-space: pre-wrap` on `p` | every design | Line breaks in field values. |
| `table-layout: fixed`, `<colgroup>`, `border-collapse` | the table designs | Line item tables. |
| Inline `<svg>` with `<clipPath>` and `<text>` | 08 | Charts. |
| `<input>`, `<select>`, `<textarea>` | 07, 14, 16 (`select` and `textarea` only in 16) | Form fields: ironpress makes them AcroForm fields (fillable). WeasyPrint needs `--pdf-forms`. |

The fixtures' data is made up (sample names, addresses and amounts). It contains no customer data.
