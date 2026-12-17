"""Extract already rendered figures from the 33-figure thesis PDF. No statistical refit."""
import argparse
import re
from pathlib import Path
from pypdf import PdfReader


def extract(source, out):
    expected = [f'{chapter}.{i}' for chapter, last in [('2', 11), ('3', 7), ('A', 14), ('C', 1)]
                for i in range(1, last + 1)]
    found = []
    for page_no, page in enumerate(PdfReader(source).pages, 1):
        if not len(page.images):
            continue
        captions = re.findall(r'Figure\s*([23AC]\.\d+)\s*\.', page.extract_text())
        # Draw order matters on pages that contain two figures.
        images = {im.name.rsplit('.', 1)[0]: im for im in page.images}
        names = [str(args[0]).lstrip('/') for args, op in page.get_contents().operations if op == b'Do']
        ordered = [images[key] for key in names if key in images]
        ids = expected[len(found):len(found)+len(ordered)]
        # The caption of 2.8 starts on the next page in the Google Docs export.
        if len(ordered) != len(images) or (captions != ids and not (ids == ['2.8'] and not captions)):
            raise ValueError(f'Check page {page_no}: expected {ids}, found {captions}. No files written.')
        found.extend(zip(ids, ordered))
    if len(found) != len(expected):
        raise ValueError(f'Expected 33 figures, found {len(found)}. Check the PDF layout.')
    out.mkdir(parents=True, exist_ok=True)
    for number, im in found:
        (out / f'Figure_{number}.{im.name.rsplit(".", 1)[-1]}').write_bytes(im.data)
    print(f'Extracted {len(found)} figures from the PDF to {out}')


if __name__ == '__main__':
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument('pdf', type=Path)
    cli.add_argument('--out', type=Path, default=Path('out/pdf_figures'))
    args = cli.parse_args()
    extract(args.pdf, args.out)
