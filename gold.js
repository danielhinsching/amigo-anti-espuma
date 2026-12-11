// Deixa uma foto "dourada": recorta o excesso, reduz e aplica um mapa de cores de ouro sobre a luminância.
// Mantém a transparência (fotos sem fundo ficam só com a pessoa).
window.toGold = async function (file, maxH = 640) {
  const url = URL.createObjectURL(file);
  const img = await new Promise((res, rej) => { const i = new Image(); i.onload = () => res(i); i.onerror = rej; i.src = url; });
  const s = Math.min(1, maxH / img.height), w = Math.round(img.width * s), h = Math.round(img.height * s);
  const c = document.createElement('canvas'); c.width = w; c.height = h;
  const x = c.getContext('2d'); x.drawImage(img, 0, 0, w, h); URL.revokeObjectURL(url);
  const d = x.getImageData(0, 0, w, h), p = d.data;
  const stops = [[0, [30, 18, 4]], [.32, [104, 66, 16]], [.58, [190, 136, 44]], [.8, [240, 206, 122]], [1, [255, 246, 214]]];
  const lut = [];
  for (let i = 0; i < 256; i++) {
    let v = i / 255; v = Math.min(1, Math.max(0, (v - .08) / .86)); v = v * v * (3 - 2 * v) * .35 + v * .65;
    let k = 1; while (k < stops.length - 1 && stops[k][0] < v) k++;
    const [a, ca] = stops[k - 1], [b, cb] = stops[k], t = (v - a) / (b - a || 1);
    lut.push(ca.map((c0, j) => Math.round(c0 + (cb[j] - c0) * t)));
  }
  for (let i = 0; i < p.length; i += 4) {
    const l = Math.round(.2126 * p[i] + .7152 * p[i + 1] + .0722 * p[i + 2]), c1 = lut[l];
    p[i] = c1[0]; p[i + 1] = c1[1]; p[i + 2] = c1[2];
  }
  x.putImageData(d, 0, 0);
  return c.toDataURL('image/webp', .86);
};
