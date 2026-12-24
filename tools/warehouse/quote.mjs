export const buyers = ["Customer 001 · Kassel","Customer 002 · Leipzig","Customer 003 · Flensburg"];
export function quote(motor, steel, qty) {
  const valid = Number.isInteger(qty) && qty > 0 && qty <= 999 && (steel || motor < 11);
  const rows = [["Drive "+motor+" kW",qty,120*motor],["Steel casing",qty,480],["Seal set",2*qty,24],["Mounting kit",qty,68]];
  if (!steel) rows[1] = ["Cast casing",qty,230];
  return { valid, rows, total: rows.reduce((v,[,q,c])=>v+q*c,0) };
}
