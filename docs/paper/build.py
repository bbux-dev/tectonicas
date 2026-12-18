# /// script
# requires-python = ">=3.12"
# dependencies = ["typst==0.15.2", "pikepdf==10.18.4"]
# ///
"""Typeset the paper with the frozen aggregates and validate the PDF before writing."""

from io import BytesIO
from pathlib import Path

import pikepdf
import typst

here = Path(__file__).resolve().parent
raw, warnings = typst.compile_with_warnings(str(here / "paper.typ"))
if warnings:
    raise RuntimeError([warning.diagnostic for warning in warnings])
output = BytesIO()
with pikepdf.Pdf.open(BytesIO(raw)) as pdf:
    # The optional default value trips older Poppler metadata readers.
    if pdf.Root.MarkInfo.get("/Suspects") is False:
        del pdf.Root.MarkInfo["/Suspects"]
    pdf.save(output)

with pikepdf.Pdf.open(output) as pdf:
    problems = pdf.check_pdf_syntax()
    if problems or len(pdf.pages) != 10:
        raise ValueError((problems, len(pdf.pages)))
    links = {str(link.A.URI) for page in pdf.pages for link in page.get("/Annots", [])}
    if len(links) != 23:
        raise ValueError(
            f"Expected 15 references, two guides and six dataset links, got {len(links)}"
        )
(here / "fieldinfer.pdf").write_bytes(output.getvalue())
