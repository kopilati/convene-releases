// qr.js — a QR code of some bytes, in byte mode at error correction M, the level the Mac
// (the qrcode crate's default) and the phone (CIQRCodeGenerator, "M") draw a card at. Written
// here rather than fetched: the card page holds the card in its fragment, and a script from
// anywhere else could read it there. ISO/IEC 18004; the shape of the code follows Project
// Nayuki's reference encoder. qr-check.mjs holds it to the qrcode crate, module for module.
//
//   QR.encode(bytes) → { size, version, mask, dark(x, y) }   null where the bytes outgrow version 40
//   QR.svg(code, label) → the code as an SVG string, with its quiet zone
(function (root) {
  "use strict";

  // Level M: [EC codewords per block, blocks] for versions 1 to 40.
  var EC = [null,
    [10, 1], [16, 1], [26, 1], [18, 2], [24, 2], [16, 4], [18, 4], [22, 4], [22, 5], [26, 5],
    [30, 5], [22, 8], [22, 9], [24, 9], [24, 10], [28, 10], [28, 11], [26, 13], [26, 14], [26, 16],
    [26, 17], [28, 17], [28, 18], [28, 20], [28, 21], [28, 23], [28, 25], [28, 26], [28, 28], [28, 29],
    [28, 31], [28, 33], [28, 35], [28, 37], [28, 38], [28, 40], [28, 43], [28, 45], [28, 47], [28, 49]];
  var FORMAT_M = 0; // M's two format bits

  function rawModules(v) {
    var n = (16 * v + 128) * v + 64;
    if (v >= 2) {
      var a = Math.floor(v / 7) + 2;
      n -= (25 * a - 10) * a - 55;
      if (v >= 7) n -= 36;
    }
    return n;
  }
  function dataCodewords(v) { return Math.floor(rawModules(v) / 8) - EC[v][0] * EC[v][1]; }

  function mul(x, y) { // GF(2^8) over 0x11D
    var z = 0;
    for (var i = 7; i >= 0; i--) { z = (z << 1) ^ ((z >>> 7) * 0x11D); z ^= ((y >>> i) & 1) * x; }
    return z;
  }
  function divisor(degree) {
    var r = []; for (var i = 0; i < degree; i++) r.push(0);
    r[degree - 1] = 1;
    var root = 1;
    for (i = 0; i < degree; i++) {
      for (var j = 0; j < degree; j++) { r[j] = mul(r[j], root); if (j + 1 < degree) r[j] ^= r[j + 1]; }
      root = mul(root, 2);
    }
    return r;
  }
  function remainder(data, div) {
    var r = div.map(function () { return 0; });
    data.forEach(function (b) {
      var f = b ^ r.shift(); r.push(0);
      for (var i = 0; i < div.length; i++) r[i] ^= mul(div[i], f);
    });
    return r;
  }

  function alignment(v) {
    if (v === 1) return [];
    var n = Math.floor(v / 7) + 2;
    var step = Math.floor((v * 8 + n * 3 + 5) / (n * 4 - 4)) * 2;
    var out = [6];
    for (var p = v * 4 + 10; out.length < n; p -= step) out.splice(1, 0, p);
    return out;
  }

  function encode(bytes, mask) {
    var v = 1;
    for (; v <= 40; v++) {
      var bits = 4 + (v < 10 ? 8 : 16) + bytes.length * 8;
      if (bits <= dataCodewords(v) * 8) break;
    }
    if (v > 40) return null;

    // The data: mode, count, bytes, terminator, padding.
    var bb = [];
    var put = function (val, len) { for (var i = len - 1; i >= 0; i--) bb.push((val >>> i) & 1); };
    put(4, 4); put(bytes.length, v < 10 ? 8 : 16);
    for (var i = 0; i < bytes.length; i++) put(bytes[i], 8);
    var cap = dataCodewords(v) * 8;
    put(0, Math.min(4, cap - bb.length));
    put(0, (8 - bb.length % 8) % 8);
    for (var pad = 0xEC; bb.length < cap; pad ^= 0xEC ^ 0x11) put(pad, 8);
    var data = [];
    for (i = 0; i < bb.length; i += 8) { var b = 0; for (var k = 0; k < 8; k++) b = b << 1 | bb[i + k]; data.push(b); }

    // Blocks, their EC, interleaved.
    var ecLen = EC[v][0], blocks = EC[v][1], raw = Math.floor(rawModules(v) / 8);
    var shorts = blocks - raw % blocks, shortLen = Math.floor(raw / blocks);
    var div = divisor(ecLen), parts = [], at = 0;
    for (i = 0; i < blocks; i++) {
      var len = shortLen - ecLen + (i < shorts ? 0 : 1);
      var d = data.slice(at, at + len); at += len;
      parts.push({ d: d, e: remainder(d, div) });
    }
    var words = [];
    for (i = 0; i <= shortLen - ecLen; i++) parts.forEach(function (p) { if (i < p.d.length) words.push(p.d[i]); });
    for (i = 0; i < ecLen; i++) parts.forEach(function (p) { words.push(p.e[i]); });

    // The function patterns.
    var size = v * 4 + 17, m = [], fn = [];
    for (i = 0; i < size; i++) { m.push(new Array(size).fill(false)); fn.push(new Array(size).fill(false)); }
    var set = function (x, y, dark) { m[y][x] = dark; fn[y][x] = true; };
    for (i = 0; i < size; i++) { set(6, i, i % 2 === 0); set(i, 6, i % 2 === 0); }
    [[3, 3], [size - 4, 3], [3, size - 4]].forEach(function (c) {
      for (var dy = -4; dy <= 4; dy++) for (var dx = -4; dx <= 4; dx++) {
        var x = c[0] + dx, y = c[1] + dy, dist = Math.max(Math.abs(dx), Math.abs(dy));
        if (x >= 0 && x < size && y >= 0 && y < size) set(x, y, dist !== 2 && dist !== 4);
      }
    });
    var al = alignment(v), last = al.length - 1;
    al.forEach(function (ax, i) {
      al.forEach(function (ay, j) {
        if ((i === 0 && j === 0) || (i === 0 && j === last) || (i === last && j === 0)) return;
        for (var dy = -2; dy <= 2; dy++) for (var dx = -2; dx <= 2; dx++)
          set(ax + dx, ay + dy, Math.max(Math.abs(dx), Math.abs(dy)) !== 1);
      });
    });
    var format = function (mask) {
      var data = FORMAT_M << 3 | mask, rem = data;
      for (var i = 0; i < 10; i++) rem = (rem << 1) ^ ((rem >>> 9) * 0x537);
      var bits = (data << 10 | rem) ^ 0x5412, bit = function (i) { return ((bits >>> i) & 1) === 1; };
      for (i = 0; i <= 5; i++) set(8, i, bit(i));
      set(8, 7, bit(6)); set(8, 8, bit(7)); set(7, 8, bit(8));
      for (i = 9; i < 15; i++) set(14 - i, 8, bit(i));
      for (i = 0; i < 8; i++) set(size - 1 - i, 8, bit(i));
      for (i = 8; i < 15; i++) set(8, size - 15 + i, bit(i));
      set(8, size - 8, true);
    };
    format(0); // reserves the format modules before the data is laid
    if (v >= 7) {
      var rem = v;
      for (i = 0; i < 12; i++) rem = (rem << 1) ^ ((rem >>> 11) * 0x1F25);
      var vbits = v << 12 | rem;
      for (i = 0; i < 18; i++) {
        var dark = ((vbits >>> i) & 1) === 1, a = size - 11 + i % 3, c = Math.floor(i / 3);
        set(a, c, dark); set(c, a, dark);
      }
    }

    // The data, in the zigzag.
    var n = 0;
    for (var right = size - 1; right >= 1; right -= 2) {
      if (right === 6) right = 5;
      for (var vert = 0; vert < size; vert++) for (var j = 0; j < 2; j++) {
        var x = right - j, up = ((right + 1) & 2) === 0, y = up ? size - 1 - vert : vert;
        if (!fn[y][x] && n < words.length * 8) { m[y][x] = ((words[n >>> 3] >>> (7 - (n & 7))) & 1) === 1; n++; }
      }
    }

    // The mask with the least penalty.
    var masks = [
      function (x, y) { return (x + y) % 2 === 0; },
      function (x, y) { return y % 2 === 0; },
      function (x, y) { return x % 3 === 0; },
      function (x, y) { return (x + y) % 3 === 0; },
      function (x, y) { return (Math.floor(x / 3) + Math.floor(y / 2)) % 2 === 0; },
      function (x, y) { return x * y % 2 + x * y % 3 === 0; },
      function (x, y) { return (x * y % 2 + x * y % 3) % 2 === 0; },
      function (x, y) { return ((x + y) % 2 + x * y % 3) % 2 === 0; }];
    var apply = function (k) {
      for (var y = 0; y < size; y++) for (var x = 0; x < size; x++) if (!fn[y][x] && masks[k](x, y)) m[y][x] = !m[y][x];
    };
    var best = 0, least = Infinity;
    for (var k = 0; k < 8; k++) {
      apply(k); format(k);
      var p = penalty(m, size);
      if (p < least) { least = p; best = k; }
      apply(k);
    }
    if (mask != null) best = mask; // for qr-check.mjs alone
    apply(best); format(best);
    return { size: size, mask: best, version: v, dark: function (x, y) { return m[y][x]; } };
  }

  function penalty(m, size) {
    var score = 0, x, y;
    var line = function (get) {
      var run = 1, s = 0;
      for (var i = 1; i < size; i++) {
        if (get(i) === get(i - 1)) { run++; if (run === 5) s += 3; else if (run > 5) s++; } else run = 1;
      }
      // 1:1:3:1:1 with four light on either side, light beyond the edge.
      for (i = -4; i < size; i++) {
        var at = function (k) { var j = i + k; return j >= 0 && j < size ? get(j) : false; };
        var core = at(4) && !at(5) && at(6) && at(7) && at(8) && !at(9) && at(10);
        if (!core) continue;
        var before = !at(0) && !at(1) && !at(2) && !at(3), after = !at(11) && !at(12) && !at(13) && !at(14);
        if (before) s += 40;
        if (after) s += 40;
      }
      return s;
    };
    for (y = 0; y < size; y++) score += line(function (i) { return m[y][i]; });
    for (x = 0; x < size; x++) score += line(function (i) { return m[i][x]; });
    var dark = 0;
    for (y = 0; y < size; y++) for (x = 0; x < size; x++) {
      if (m[y][x]) dark++;
      if (x + 1 < size && y + 1 < size && m[y][x] === m[y][x + 1] && m[y][x] === m[y + 1][x] && m[y][x] === m[y + 1][x + 1]) score += 3;
    }
    var total = size * size;
    score += (Math.ceil(Math.abs(dark * 20 - total * 10) / total) - 1) * 10;
    return score;
  }

  // The code as SVG: one path of its dark modules, inside a quiet zone of four.
  function svg(code, label) {
    var d = "";
    for (var y = 0; y < code.size; y++) for (var x = 0; x < code.size; x++)
      if (code.dark(x, y)) d += "M" + (x + 4) + " " + (y + 4) + "h1v1h-1z";
    var w = code.size + 8;
    return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ' + w + " " + w + '" shape-rendering="crispEdges" role="img" aria-label="' +
      String(label).replace(/[&<>"]/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" }[c]; }) +
      '"><rect width="' + w + '" height="' + w + '" fill="#fff"/><path d="' + d + '" fill="#000"/></svg>';
  }

  root.QR = { encode: encode, svg: svg };
})(typeof window !== "undefined" ? window : globalThis);
