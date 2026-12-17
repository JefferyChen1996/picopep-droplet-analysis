"""Detect droplets in a fluorescence micrograph and measure their brightness.

Single-image analysis:
1. Read the micrograph, convert to greyscale and Gaussian-blur it.
2. Detect circular droplets with a Hough circle transform (OpenCV).
3. Measure the mean grey value inside each detected circle.
4. Write a table (circle id, centre x, centre y, radius, mean brightness) to CSV
   and optionally save an overlay image with the detected circles.

For batch processing of a whole folder, see auto_process_circles_and_brightness.py.

Example
-------
python find_circles_and_brightness.py image.png -o brightness.csv \
    --min-radius 50 --max-radius 50 --save-overlay overlay.png
"""

import argparse

import cv2
import numpy as np
import pandas as pd
import matplotlib as mpl

IMAGE_EXTENSIONS = ('.png', '.tif', '.tiff', '.jpg', '.jpeg', '.bmp')


def parse_args():
    parser = argparse.ArgumentParser(
        description='Detect droplets in a micrograph and measure their mean brightness.')
    parser.add_argument('image', help='Path to the input micrograph.')
    parser.add_argument('-o', '--output', default='brightness.csv',
                        help='Output CSV path (default: brightness.csv).')
    parser.add_argument('--min-radius', type=int, default=50,
                        help='Minimum droplet radius in pixels (default: 50).')
    parser.add_argument('--max-radius', type=int, default=50,
                        help='Maximum droplet radius in pixels (default: 50).')
    parser.add_argument('--save-overlay', default=None,
                        help='Optional path for an overlay image with detected circles.')
    return parser.parse_args()


def main():
    args = parse_args()

    # Read image and prepare for circle detection
    image = cv2.imread(args.image)
    if image is None:
        raise FileNotFoundError(f'Could not read image: {args.image}')
    im_gray = cv2.cvtColor(image, cv2.COLOR_BGR2GRAY)
    im_gauss = cv2.GaussianBlur(im_gray, (7, 7), 1.5, 0)
    output = image.copy()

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

    data_list = []
    if circles is not None:
        circles = np.uint16(np.around(circles))

        for k, (x, y, r) in enumerate(circles[0, :]):
            # Draw the detected circle on the overlay image
            cv2.circle(output, (x, y), int(r * 0.85), (0, 0, 255), 1)

            # Mask out the circle and compute the mean brightness inside it
            mask = np.zeros(im_gray.shape, dtype='uint8')
            cv2.circle(mask, (x, y), r, (255, 255, 255), -1)
            circle_brightness = cv2.mean(im_gray, mask=mask)[0]

            data_list.append([k, x, y, r, circle_brightness])
    else:
        print('No circles found')

    data = pd.DataFrame(columns=['circle_id', 'x', 'y', 'r', 'b'], data=data_list)
    data.to_csv(args.output, index=False)
    print(f'{len(data)} droplets written to {args.output}')

    if args.save_overlay:
        cv2.imwrite(args.save_overlay, output)


if __name__ == '__main__':
    main()
