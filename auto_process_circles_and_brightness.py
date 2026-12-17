"""Batch analysis: droplet brightness in fluorescence micrographs.

Processes every image in an input folder:
1. Read each micrograph and automatically stretch its contrast (0.25% histogram clipping).
2. Detect circular droplets with a Hough circle transform (OpenCV).
3. Measure the mean grey value inside each detected circle.
4. For each image, write a CSV table (circle id, centre x, centre y, radius, mean
   brightness), a brightness histogram (PNG) and an overlay image with the
   detected circles (PNG) to the output folder.

Example
-------
python auto_process_circles_and_brightness.py -i input_files -o output_files \
    --min-radius 55 --max-radius 55
"""

import argparse
import os

import cv2
import numpy as np
import pandas as pd
import matplotlib as mpl
import matplotlib.pyplot as plt

from enhance import automatic_brightness_and_contrast

IMAGE_EXTENSIONS = ('.png', '.tif', '.tiff', '.jpg', '.jpeg', '.bmp')


def parse_args():
    parser = argparse.ArgumentParser(
        description='Batch-measure droplet brightness in all micrographs of a folder.')
    parser.add_argument('-i', '--input-dir', default='input_files',
                        help='Folder with the input micrographs (default: input_files).')
    parser.add_argument('-o', '--output-dir', default='output_files',
                        help='Folder for CSV/PNG outputs (default: output_files).')
    parser.add_argument('--min-radius', type=int, default=55,
                        help='Minimum droplet radius in pixels (default: 55).')
    parser.add_argument('--max-radius', type=int, default=55,
                        help='Maximum droplet radius in pixels (default: 55).')
    return parser.parse_args()


def main():
    args = parse_args()
    os.makedirs(args.output_dir, exist_ok=True)

    files = sorted(f for f in os.listdir(args.input_dir)
                   if f.lower().endswith(IMAGE_EXTENSIONS))
    if not files:
        raise FileNotFoundError(
            f'No images found in {args.input_dir} ({", ".join(IMAGE_EXTENSIONS)})')

    for file in files:
        print('Processing: ', file)

        # Read image, auto-adjust contrast (saturate 0.25% of pixels), convert to greyscale
        image = cv2.imread(os.path.join(args.input_dir, file))
        if image is None:
            print('  Skipping unreadable file: ', file)
            continue
        image, _, _ = automatic_brightness_and_contrast(image)
        im_gray = cv2.cvtColor(image, cv2.COLOR_BGR2GRAY)
        im_gray = cv2.GaussianBlur(im_gray, ksize=(7, 7), sigmaX=1.5, sigmaY=1.5)
        img_out = image.copy()

        # Colour palette used to draw the detected circles
        cmap = mpl.colormaps['hsv']
        cmap = cmap(np.linspace(0, 1, 50))
        cmap = np.interp(x=cmap, xp=[0, 1], fp=[0, 255])

        # Detect circles (Hough gradient method on the greyscale image)
        circles = cv2.HoughCircles(im_gray,
                                    cv2.HOUGH_GRADIENT,
                                    1.5,
                                    100,
                                    param1=50,
                                    param2=1,
                                    minRadius=args.min_radius,
                                    maxRadius=args.max_radius
                                    )

        # Data storing list
        data_list = []
        if circles is not None:
            circles = np.uint16(np.around(circles))

            # Draw circle on image and compute brightness
            for k, (x, y, r) in enumerate(circles[0, :]):
                # Draw circle
                cv2.circle(img_out, (x, y), int(r * 0.85), (0, 0, 255), 1)

                # Create mask for circle and compute mean brightness inside it
                mask = np.zeros(im_gray.shape, dtype='uint8')
                cv2.circle(mask, (x, y), r, (255, 255, 255), -1)
                circle_brightness = cv2.mean(im_gray, mask=mask)[0]

                # Save to list
                data_list.append([k, x, y, r, circle_brightness])

            # Create dataframe and histogram of brightness
            data = pd.DataFrame(columns=['circle_id', 'x', 'y', 'r', 'b'], data=data_list)
            plt.figure()
            data.hist(column='b', bins=50)

            # Save data
            stem = os.path.splitext(file)[0]
            plt.savefig(os.path.join(args.output_dir, f'hist_{stem}.png'))
            plt.close()
            cv2.imwrite(os.path.join(args.output_dir, f'circles_{stem}.png'), img_out)
            data.to_csv(os.path.join(args.output_dir, f'brightness_{stem}.csv'), index=False)
        else:
            print('No circles found')


if __name__ == '__main__':
    main()
