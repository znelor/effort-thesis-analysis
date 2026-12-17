"""Export the saved thesis plots or test the simulation pipeline. No participant-level files required."""
import argparse
import base64
import json
import re
from pathlib import Path

import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
import pandas as pd
from PIL import Image

from hewitt_sensitivity import plot, study_design

ROOT = Path(__file__).resolve().parent
EXPECTED = {'2.1', 'C.1'} | {f'3.{i}' for i in range(1,8)} | {f'A.{i}' for i in range(1,15)}


def saved(folder):
    """Recover inline images without executing any notebook code."""
    files = {}
    for path in sorted((ROOT/'thesis').glob('*.ipynb')):
        cells = json.loads(path.read_text(encoding='utf8'))['cells']
        for pos, cell in enumerate(cells):
            match = re.match(r'### Figure ([23AC]\.\d+):', ''.join(cell['source']))
            if not match:
                continue
            number = match[1]
            images = [item['data']['image/png'] for item in cells[pos+1].get('outputs', [])
                      if 'image/png' in item.get('data', {})]
            if len(images) != 1 or number in files:
                raise ValueError(f'Check the saved output for {number} in {path.name}')
            files[number] = folder/f'Figure_{number}.png'
            files[number].write_bytes(base64.b64decode(''.join(images[0])))
    return files


def example(folder):
    """Run 21 figures on simulated data plus 2.1 with a fictional population."""
    from effort import run
    from effort.extras.population import run as compare
    data = ROOT/'example_data'
    x, counts = study_design(data/'trials.csv')
    if counts.sum() != 24*2*60 or not (x[:,0]*x[:,1] < 0).all():
        raise ValueError('Check offers must not enter the sensitivity model')
    run(data, out=folder/'simulation')
    compare(data, [ROOT/'example_reference.csv'], out=folder/'reference')
    files = {f.name.split('_')[0][3:]: f for f in (folder/'simulation'/'figures').glob('fig*.png')}
    files['2.1'] = folder/'reference'/'figures'/'01_sample_vs_example_reference.png'
    for f in files.values():
        if f.with_suffix('.pdf').read_bytes()[:5] != b'%PDF-':
            raise ValueError(f'Invalid PDF for {f}')
    return files


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--example', action='store_true', help='Run the simulated analysis instead of exporting saved PNGs')
    args = parser.parse_args()
    folder = ROOT/'out'/('example' if args.example else 'saved')
    folder.mkdir(parents=True, exist_ok=True)
    files = example(folder) if args.example else saved(folder)
    estimates = pd.read_csv(ROOT/'example_thesis_estimates.csv', index_col='fit')
    plt.close(plot(estimates, folder))
    files['A.14'] = folder/'Figure_A14.png'
    if set(files) != EXPECTED:
        raise ValueError(f'Unexpected or missing figure IDs: {set(files) ^ EXPECTED}')
    for file in files.values():
        with Image.open(file) as img:
            img.verify()
    print(f'Validated {len(files)} PNG files under {folder}. A.14 uses thesis summaries.')


if __name__ == '__main__':
    main()
