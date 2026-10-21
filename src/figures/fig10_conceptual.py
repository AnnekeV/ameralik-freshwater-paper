#!/usr/bin/env python3
# fig10_conceptual.py  -  Fig. 10: conceptual seasonal cycle (joins four hand-drawn panels)
#   Author:  Anneke Vries  |  last worked on: 2026-07-16
#   Aim:     put panels Q1-Q4 in a 2x2 grid, keeping them as vector graphics
#   In:      data/external/conceptual_panels/Q1.pdf ... Q4.pdf (run from that folder)
#   Out:     Q1-Q4_grid.pdf (the Makefile moves it to reports/figures/fig10_conceptual.pdf)
"""
combine_grid.py
Combines Q1.pdf, Q2.pdf, Q3.pdf, Q4.pdf into a 2x2 grid on a single page.

mamba activate pdfgrid

Layout:
  [ Q1 | Q2 ]
  [ Q3 | Q4 ]

Requirements:
  pip install pypdf reportlab pdfrw
"""

import sys, io
from pathlib import Path
from pypdf import PdfReader
from reportlab.pdfgen.canvas import Canvas
from reportlab.lib.utils import ImageReader

# ── configuration ─────────────────────────────────────────────────────────────

INPUT_FILES = ["Q1.pdf", "Q2.pdf", "Q3.pdf", "Q4.pdf"]   # TL, TR, BL, BR
OUTPUT_FILE = "Q1-Q4_grid.pdf"
MARGIN      = 20    # points around the whole page
COL_GAP     = 10    # points between left and right columns
ROW_GAP     = 2     # points between top and bottom rows

# ── helpers ───────────────────────────────────────────────────────────────────

def page_size(pdf_path):
    r = PdfReader(pdf_path)
    p = r.pages[0]
    return float(p.mediabox.width), float(p.mediabox.height)

# ── main ──────────────────────────────────────────────────────────────────────

def build_grid():
    for f in INPUT_FILES:
        if not Path(f).exists():
            sys.exit(f"❌  {f} not found — run from the folder containing Q1-Q4.pdf")

    sizes  = [page_size(f) for f in INPUT_FILES]
    cell_w = max(w for w, h in sizes)
    cell_h = max(h for w, h in sizes)

    page_w = 2 * MARGIN + COL_GAP + 2 * cell_w
    page_h = 2 * MARGIN + ROW_GAP + 2 * cell_h

    # cell bottom-left origins (y=0 at bottom in PDF space)
    origins = [
        (MARGIN,                    MARGIN + ROW_GAP + cell_h),  # Q1 top-left
        (MARGIN + COL_GAP + cell_w, MARGIN + ROW_GAP + cell_h),  # Q2 top-right
        (MARGIN,                    MARGIN),                      # Q3 bot-left
        (MARGIN + COL_GAP + cell_w, MARGIN),                      # Q4 bot-right
    ]

    # prefer vector (pdfrw) → fall back to raster (PyMuPDF)
    try:
        from pdfrw import PdfReader as PRReader
        from pdfrw.buildxobj import pagexobj
        from pdfrw.toreportlab import makerl
        _use_pdfrw = True
    except ImportError:
        _use_pdfrw = False

    c = Canvas(OUTPUT_FILE, pagesize=(page_w, page_h))

    for pdf_path, (ox, oy), (src_w, src_h) in zip(INPUT_FILES, origins, sizes):
        scale    = min(cell_w / src_w, cell_h / src_h)
        scaled_w = src_w * scale
        scaled_h = src_h * scale
        tx = ox + (cell_w - scaled_w) / 2
        ty = oy + (cell_h - scaled_h) / 2

        if _use_pdfrw:
            pr   = PRReader(pdf_path)
            xobj = pagexobj(pr.pages[0])
            rl   = makerl(c, xobj)
            c.saveState()
            c.translate(tx, ty)
            c.scale(scale, scale)
            c.doForm(rl)
            c.restoreState()
            method = "vector"
        else:
            try:
                import fitz
                doc = fitz.open(pdf_path)
                pix = doc[0].get_pixmap(matrix=fitz.Matrix(3, 3), alpha=False)
                buf = io.BytesIO(pix.tobytes("png"))
                c.drawImage(ImageReader(buf), tx, ty, width=scaled_w, height=scaled_h)
                method = "raster(pymupdf)"
            except ImportError:
                sys.exit("Install pdfrw or PyMuPDF:\n  pip install pdfrw\n  pip install pymupdf")

        print(f"  ✓  {Path(pdf_path).stem}  {src_w:.0f}×{src_h:.0f}pt  "
              f"scale={scale:.3f}  ({method})")

    c.save()
    print(f"\n✅  {OUTPUT_FILE}  —  {page_w:.0f}×{page_h:.0f} pt  "
          f"({page_w/72*2.54:.1f}×{page_h/72*2.54:.1f} cm)")


if __name__ == "__main__":
    build_grid()