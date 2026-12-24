#!/usr/bin/env python3
"""Compare a Python 4x4 reference with the FPGA's cycle-count latency."""

import argparse
import time


MATRIX_A = (
    (1, 2, 3, 4),
    (-1, 0, 1, 2),
    (127, -128, 1, -1),
    (-4, -3, -2, -1),
)
MATRIX_B = (
    (5, 1, 0, -2),
    (0, 3, 1, 1),
    (-1, 2, 4, 0),
    (2, -1, -3, 1),
)
FPGA_CYCLES = 5
MACS_PER_MATRIX = 4 * 4 * 4


def multiply(a, b):
    return [
        [
            sum(a[row][k] * b[k][col] for k in range(4))
            for col in range(4)
        ]
        for row in range(4)
    ]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--iterations", type=int, default=20_000)
    parser.add_argument("--clock-hz", type=float, default=100_000_000)
    parser.add_argument(
        "--cpu-power-w",
        type=float,
        help="measured average host CPU power in watts during the benchmark",
    )
    parser.add_argument(
        "--fpga-power-mw",
        type=float,
        help="measured average FPGA board power in milliwatts during operation",
    )
    args = parser.parse_args()

    if args.iterations <= 0 or args.clock_hz <= 0:
        parser.error("--iterations and --clock-hz must be greater than zero")
    if args.cpu_power_w is not None and args.cpu_power_w <= 0:
        parser.error("--cpu-power-w must be greater than zero")
    if args.fpga_power_mw is not None and args.fpga_power_mw <= 0:
        parser.error("--fpga-power-mw must be greater than zero")

    expected = multiply(MATRIX_A, MATRIX_B)
    start = time.perf_counter()
    result = None
    for _ in range(args.iterations):
        result = multiply(MATRIX_A, MATRIX_B)
    elapsed = time.perf_counter() - start

    if result != expected:
        raise RuntimeError("Python benchmark result did not match its reference")

    cpu_seconds_per_matrix = elapsed / args.iterations
    fpga_seconds_per_matrix = FPGA_CYCLES / args.clock_hz
    cpu_macs_per_second = MACS_PER_MATRIX * args.iterations / elapsed
    fpga_macs_per_second = MACS_PER_MATRIX / fpga_seconds_per_matrix

    print("4x4 signed-int8 matrix multiplication")
    print(f"Python CPU: {cpu_seconds_per_matrix * 1e6:.3f} us/matrix")
    print(f"            {cpu_macs_per_second:,.0f} MAC/s")
    print(
        f"FPGA model: {FPGA_CYCLES} cycles/matrix at {args.clock_hz:,.0f} Hz "
        f"= {fpga_seconds_per_matrix * 1e6:.3f} us/matrix"
    )
    print(f"            {fpga_macs_per_second:,.0f} MAC/s")
    print(f"Cycle-count speedup over this Python run: {cpu_seconds_per_matrix / fpga_seconds_per_matrix:.2f}x")

    if args.cpu_power_w is not None and args.fpga_power_mw is not None:
        cpu_energy_j = args.cpu_power_w * cpu_seconds_per_matrix
        fpga_energy_j = (args.fpga_power_mw / 1000) * fpga_seconds_per_matrix
        print(f"CPU energy:  {cpu_energy_j * 1e6:.3f} uJ/matrix")
        print(f"FPGA energy: {fpga_energy_j * 1e6:.3f} uJ/matrix")
        print(f"Energy ratio (CPU/FPGA): {cpu_energy_j / fpga_energy_j:.2f}x")
    elif args.cpu_power_w is not None or args.fpga_power_mw is not None:
        print("Energy comparison omitted: provide both measured power values.")
    else:
        print("Energy comparison omitted: power is not measured by this script.")


if __name__ == "__main__":
    main()
