# Droplet analysis code (PicoPep manuscript)

Custom analysis code supporting the manuscript:

> Chen et al., "Droplet-based screening of GPCR agonist discovery" (title to be
> updated), *Nature Communications* (2026). DOI: to be added upon publication.

The repository contains two independent modules used in the study:

| Folder | Language | Purpose |
|---|---|---|
| `python/droplet-image-analysis/` | Python (OpenCV) | Detect droplets in fluorescence micrographs and measure their brightness |
| `matlab/pmt-trace-analysis/` | MATLAB | Analyse dual-channel photomultiplier tube (PMT) traces from fluorescence-activated droplet sorting (FADS) |

## Contents

### Python: droplet image analysis (`python/droplet-image-analysis/`)

- `enhance.py` — automatic brightness/contrast optimisation with histogram clipping (helper module)
- `find_circles_and_brightness.py` — single-image analysis: Hough circle detection of droplets and measurement of the mean grey value inside each droplet
- `auto_process_circles_and_brightness.py` — batch version for all images in a folder; writes one CSV, one brightness histogram and one overlay image per input image

### MATLAB: PMT droplet trace analysis (`matlab/pmt-trace-analysis/`)

- `PMT_code_Jeffery.m`, `PMT_code_Eunhee.m` — analysis of dual-channel PMT
  traces recorded during droplet sorting. The two scripts are variants with
  different acquisition settings (PMT voltage thresholds and droplet width
  gates) matching the two instrument configurations used in the study
- `linspecer.m` — third-party colour palette function by Jonathan Lansey
  (MATLAB File Exchange), required by the two scripts above

## Requirements

### Python

Tested with Python 3.9. Install the dependencies with:

```bash
pip install -r requirements.txt
```

Package versions are pinned to those reported in the Methods section of the
manuscript (OpenCV 4.6.0, scikit-image 0.19.3).

### MATLAB

MATLAB R2023a or later, with the **Signal Processing Toolbox** (`findpeaks`,
`pulseperiod` are used by the analysis scripts).

## Usage

### 1. Droplet brightness in fluorescence micrographs (Python)

Single image:

```bash
cd python/droplet-image-analysis
python find_circles_and_brightness.py my_image.png -o brightness.csv \
    --min-radius 50 --max-radius 50 --save-overlay overlay.png
```

Batch processing of a folder:

```bash
cd python/droplet-image-analysis
python auto_process_circles_and_brightness.py -i input_files -o output_files \
    --min-radius 55 --max-radius 55
```

Notes:

- `--min-radius` / `--max-radius` must match the droplet radius in pixels in
  your micrographs (50 or 55 px in the configurations used in the study).
- Output CSV columns: `circle_id`, `x`, `y` (droplet centre), `r` (radius),
  `b` (mean grey value inside the droplet).
- The batch script applies automatic contrast stretching (0.25% histogram
  clipping) to every image before detection.

### 2. PMT droplet traces (MATLAB)

1. Open `matlab/pmt-trace-analysis/` in MATLAB.
2. Edit the `Path` variable at the top of the script to point to the folder
   containing your raw acquisition files (binary files with `acq` in their
   names). The published scripts ship with a placeholder
   (`fullfile('.', 'example_acquisition_data')`).
3. Adjust the PMT thresholds and droplet width gates for your acquisition
   (variables `lower/upper_limit_PMT1/2` and `lower/upper_droplet_width_1/2`);
   see the comments in the scripts. The PMT threshold typically lies between
   0.03 and 0.07 V and must be set per run.
4. Run the script. It produces:
   - histograms of the PMT voltage per droplet,
   - scatter plots of droplet residence time vs PMT voltage (all droplets,
     gated droplets and sorted droplets),
   - `Data_PMT1`, `Data_PMT2` and `Sorting` `.mat` files with the extracted
     per-droplet values and sort-event counts.

Raw data format: big-endian `uint32` binary files whose names contain `acq`.
Each file contains three interleaved channels (PMT1, PMT2 and the sort-gate
signal); the values are scaled by 3276.8 to obtain volts.

## License and credits

- The analysis scripts in this repository are released under the MIT license
  (see `LICENSE`).
- The MATLAB PMT trace analysis scripts were written by Ankit Jain (de Mello
  group, ETH Zurich), copyright June 2022. For the publication release, only
  the hard-coded data folder path was replaced by a configurable placeholder;
  the analysis logic is unchanged.
- `linspecer.m` is a third-party function by Jonathan Lansey, redistributed
  under its original terms with its copyright notice retained.
- `enhance.py` adapts an automatic brightness/contrast routine originally
  published on StackOverflow (CC BY-SA 4.0; link in the file).

## Citation

If you use this code, please cite the accompanying manuscript (reference to
be added upon publication).
