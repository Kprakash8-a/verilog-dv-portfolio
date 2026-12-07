import random

NUM_VECTORS = 200
SEED = 42  # Fixed seed ensures bugs are 100% reproducible!

def compute_golden(op, a, b):
    """Python Golden Reference Model for the 4-bit ALU"""
    if op == 0:
        res = (a + b) & 0xF       # & 0xF mimics 4-bit hardware wrap-around
    elif op == 1:
        res = (a - b) & 0xF
    elif op == 2:
        res = a & b
    elif op == 3:
        res = a | b
    zero = 1 if res == 0 else 0
    return res, zero

def generate_hex_file(filename="alu_vectors.hex", seed=SEED):
    random.seed(seed)
    vectors = []

    # 1. Constrained Corner Cases (50% weight on subtraction to catch underflow/zero bugs)
    corner_cases = [(0, 0, 0), (0, 15, 15), (1, 5, 5), (1, 3, 7)]
    for op, a, b in corner_cases:
        res, zero = compute_golden(op, a, b)
        packed = (op << 14) | (a << 10) | (b << 6) | (res << 2) | (zero << 1)
        vectors.append(f"{packed:04x}")

    # 2. Constrained Random Vectors
    for _ in range(NUM_VECTORS - len(corner_cases)):
        # Constrain 'op' so subtraction (1) is tested twice as often as other ops
        op = random.choices([0, 1, 2, 3], weights=[1, 2, 1, 1])[0]
        a = random.randint(0, 15)
        # 20% of the time, force b == a to heavily stress-test the 'zero' flag!
        b = a if random.random() < 0.20 else random.randint(0, 15)

        res, zero = compute_golden(op, a, b)
        packed = (op << 14) | (a << 10) | (b << 6) | (res << 2) | (zero << 1)
        vectors.append(f"{packed:04x}")

    with open(filename, "w") as f:
        f.write("\n".join(vectors) + "\n")

    print(f"Generated {len(vectors)} constrained-random vectors in {filename} (seed={seed})")

if __name__ == "__main__":
    generate_hex_file()
