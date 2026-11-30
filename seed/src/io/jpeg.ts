/**
 * A tiny baseline JPEG encoder for placeholder post photos (TR-SEED-01 "posts with photos").
 * Every 8x8 block has one flat colour, so each block needs only its DC coefficient: no DCT,
 * quantisation table of ones, standard DC Huffman table and a one-symbol AC table (EOB).
 * Output is a valid JFIF file any decoder reads; the same input gives the same bytes.
 */

export type Rgb = readonly [number, number, number];

/** Colour of the 8x8 block at block column bx, block row by. */
export type BlockPainter = (bx: number, by: number) => Rgb;

class BitWriter {
  private readonly bytes: number[] = [];
  private acc = 0;
  private n = 0;

  write(code: number, length: number): void {
    for (let i = length - 1; i >= 0; i--) {
      this.acc = (this.acc << 1) | ((code >> i) & 1);
      this.n++;
      if (this.n === 8) this.flushByte();
    }
  }

  private flushByte(): void {
    this.bytes.push(this.acc);
    if (this.acc === 0xff) this.bytes.push(0x00); // byte stuffing
    this.acc = 0;
    this.n = 0;
  }

  finish(): number[] {
    while (this.n !== 0) this.write(1, 1); // pad with ones
    return this.bytes;
  }
}

/** Standard luminance DC table (ITU T.81 K.3): code lengths and values 0..11. */
const DC_BITS = [0, 1, 5, 1, 1, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0];
const DC_VALUES = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11];
/** AC table with one symbol: 0x00 (EOB), code "0". */
const AC_BITS = [1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0];
const AC_VALUES = [0x00];

function canonicalCodes(bits: number[], values: number[]): Map<number, { code: number; length: number }> {
  const out = new Map<number, { code: number; length: number }>();
  let code = 0;
  let k = 0;
  for (let len = 1; len <= 16; len++) {
    for (let i = 0; i < (bits[len - 1] as number); i++) {
      out.set(values[k++] as number, { code, length: len });
      code++;
    }
    code <<= 1;
  }
  return out;
}

const DC_CODES = canonicalCodes(DC_BITS, DC_VALUES);
const EOB = canonicalCodes(AC_BITS, AC_VALUES).get(0) as { code: number; length: number };

function clampByte(v: number): number {
  return Math.max(0, Math.min(255, Math.round(v)));
}

function toYCbCr([r, g, b]: Rgb): [number, number, number] {
  return [
    clampByte(0.299 * r + 0.587 * g + 0.114 * b),
    clampByte(128 - 0.168736 * r - 0.331264 * g + 0.5 * b),
    clampByte(128 + 0.5 * r - 0.418688 * g - 0.081312 * b),
  ];
}

function writeDc(w: BitWriter, diff: number): void {
  const abs = Math.abs(diff);
  const size = abs === 0 ? 0 : Math.floor(Math.log2(abs)) + 1;
  const entry = DC_CODES.get(size);
  if (!entry) throw new Error(`DC diff ${diff} out of range`);
  w.write(entry.code, entry.length);
  if (size > 0) w.write(diff >= 0 ? diff : diff + (1 << size) - 1, size);
}

function segment(marker: number, payload: number[]): number[] {
  const len = payload.length + 2;
  return [0xff, marker, (len >> 8) & 0xff, len & 0xff, ...payload];
}

export function encodeJpeg(width: number, height: number, paint: BlockPainter): Uint8Array {
  if (width % 8 !== 0 || height % 8 !== 0) throw new Error('width and height must be multiples of 8');
  const out: number[] = [0xff, 0xd8];
  // APP0 JFIF 1.01, no density units.
  out.push(...segment(0xe0, [0x4a, 0x46, 0x49, 0x46, 0x00, 1, 1, 0, 0, 1, 0, 1, 0, 0]));
  // DQT: table 0, all ones (flat blocks lose nothing).
  out.push(...segment(0xdb, [0x00, ...new Array<number>(64).fill(1)]));
  // SOF0: 8-bit, 3 components, no subsampling, all on table 0.
  out.push(
    ...segment(0xc0, [8, (height >> 8) & 0xff, height & 0xff, (width >> 8) & 0xff, width & 0xff, 3,
      1, 0x11, 0, 2, 0x11, 0, 3, 0x11, 0]),
  );
  out.push(...segment(0xc4, [0x00, ...DC_BITS, ...DC_VALUES, 0x10, ...AC_BITS, ...AC_VALUES]));
  out.push(...segment(0xda, [3, 1, 0x00, 2, 0x00, 3, 0x00, 0, 63, 0]));

  const w = new BitWriter();
  const pred = [0, 0, 0];
  for (let by = 0; by < height / 8; by++) {
    for (let bx = 0; bx < width / 8; bx++) {
      const ycc = toYCbCr(paint(bx, by));
      for (let c = 0; c < 3; c++) {
        // Flat block: DC = 8 * (value - 128) with the orthonormal FDCT and quantiser 1.
        const dc = 8 * ((ycc[c] as number) - 128);
        writeDc(w, dc - (pred[c] as number));
        pred[c] = dc;
        w.write(EOB.code, EOB.length);
      }
    }
  }
  out.push(...w.finish(), 0xff, 0xd9);
  return Uint8Array.from(out);
}

/**
 * A simple "photo" placeholder: a vertical gradient between two colours with a round disc,
 * drawn in 8 px blocks. 800x600 by default.
 */
export function placeholderPhoto(
  top: Rgb,
  bottom: Rgb,
  disc: Rgb,
  discAt: { x: number; y: number; r: number },
  width = 800,
  height = 600,
): Uint8Array {
  const rows = height / 8;
  return encodeJpeg(width, height, (bx, by) => {
    const cx = bx * 8 + 4;
    const cy = by * 8 + 4;
    const dx = cx - discAt.x;
    const dy = cy - discAt.y;
    if (dx * dx + dy * dy <= discAt.r * discAt.r) return disc;
    const t = by / Math.max(1, rows - 1);
    return [
      top[0] + (bottom[0] - top[0]) * t,
      top[1] + (bottom[1] - top[1]) * t,
      top[2] + (bottom[2] - top[2]) * t,
    ];
  });
}
