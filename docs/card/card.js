// The card page: the card link in this page's fragment (`#c=…&p=…`, the query of an
// aegis://card link, app/src/link.rs `web`), drawn as the QR convene scans, with the link to
// copy and, on a phone, to open. The name shown is the one the card gives itself, read and not
// verified here: convene verifies the card's signature when it takes the link (Aegis 5.4).
(function () {
  "use strict";
  addEventListener("hashchange", function () { location.reload(); });
  var fragment = location.hash.slice(1);
  var shown = document.getElementById("shown"), none = document.getElementById("none");
  if (!/^c=[A-Za-z0-9_-]+(&[a-z]=[A-Za-z0-9._~:%-]*)*$/.test(fragment)) { none.hidden = false; return; }
  var link = "aegis://card?" + fragment;
  var c = fragment.slice(2).split("&")[0];

  var card = bytes64(c);
  // A card is a CBOR map; anything else after c= is no card.
  if (!card || card.length === 0 || card[0] >> 5 !== 5) { none.hidden = false; return; }
  // Since D237 a full link is near what a code holds, and a link with hints past it: the page
  // then shows the link to copy and open, without a code (D312; the app shows a short one).
  var code = QR.encode(Array.from(new TextEncoder().encode(link)));

  var name = display(card);
  if (name) {
    document.getElementById("who").textContent = name;
    document.getElementById("claim").hidden = false;
    document.title = name + " on convene";
  }
  document.getElementById("card").textContent = link;
  if (code) {
    var svg = QR.svg(code, name ? "The card of " + name + ", as a QR code" : "A card, as a QR code");
    document.getElementById("qr").innerHTML = svg;
    document.getElementById("save").href = URL.createObjectURL(new Blob([svg], { type: "image/svg+xml" }));
  } else {
    document.getElementById("qr").hidden = true;
    document.getElementById("save").hidden = true;
  }
  // The phone's convene opens aegis:// links (D141); the Mac's names no scheme, so a computer
  // is told to copy and paste instead.
  if (matchMedia("(pointer: coarse)").matches) {
    var open = document.getElementById("open");
    open.href = link;
    open.hidden = false;
  }
  shown.hidden = false;

  function bytes64(text) {
    try {
      var bin = atob(text.replace(/-/g, "+").replace(/_/g, "/") + "===".slice((text.length + 3) % 4));
      var out = new Uint8Array(bin.length);
      for (var i = 0; i < bin.length; i++) out[i] = bin.charCodeAt(i);
      return out;
    } catch (e) { return null; }
  }

  // The card's "display", read from its CBOR map; null for anything else.
  function display(b) {
    if (!b) return null;
    var at = 0;
    function head() {
      if (at >= b.length) throw 0;
      var first = b[at++], major = first >> 5, info = first & 31, n = info;
      if (info === 24) n = b[at++];
      else if (info === 25) { n = b[at] << 8 | b[at + 1]; at += 2; }
      else if (info === 26) { n = ((b[at] << 24) >>> 0) + (b[at + 1] << 16 | b[at + 2] << 8 | b[at + 3]); at += 4; }
      else if (info === 27) { at += 8; n = 0; if (major !== 0 && major !== 1 && major !== 7) throw 0; }
      else if (info > 27) throw 0;
      return { major: major, n: n };
    }
    function text(h) {
      if (at + h.n > b.length) throw 0;
      var s = new TextDecoder("utf-8", { fatal: true }).decode(b.subarray(at, at + h.n));
      at += h.n;
      return s;
    }
    function skip(h) {
      if (h.major === 2 || h.major === 3) { at += h.n; if (at > b.length) throw 0; }
      else if (h.major === 4) for (var i = 0; i < h.n; i++) skip(head());
      else if (h.major === 5) for (var j = 0; j < 2 * h.n; j++) skip(head());
      else if (h.major === 6) skip(head());
    }
    try {
      var map = head();
      if (map.major !== 5) return null;
      for (var i = 0; i < map.n; i++) {
        var k = head();
        if (k.major !== 3) { skip(k); skip(head()); continue; }
        var key = text(k), v = head();
        if (key === "display" && v.major === 3) return text(v).trim().slice(0, 80) || null;
        skip(v);
      }
    } catch (e) {}
    return null;
  }
})();
