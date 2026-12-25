const root = document.documentElement.dataset.root, tongue = document.documentElement.lang;
const plain = s => s.toLowerCase().normalize("NFD").replace(/[\u0300-\u036f']/g, "");

const box = document.querySelector("#find"), found = document.querySelector("#found");
let pages;
box.addEventListener("input", async () => {
	const want = plain(box.value.trim());
	if (!want) return found.replaceChildren();
	pages ??= fetch(`${root}${tongue}/search.json`).then(r => r.json());
	const all = await pages;
	if (plain(box.value.trim()) !== want) return;
	const hits = all.filter(p => plain(p[0]).includes(want)).sort((a, b) => plain(a[0]).indexOf(want) - plain(b[0]).indexOf(want)).slice(0, 12);
	found.replaceChildren(...hits.map(([name, kind, href, pic]) => {
		const a = document.createElement("a");
		a.href = `${root}${tongue}/${href}`;
		if (pic) { const i = new Image(); i.src = root + pic; i.alt = ""; a.append(i); }
		const small = document.createElement("small");
		small.textContent = kind;
		a.append(name, small);
		return a;
	}));
	if (!hits.length) { const p = document.createElement("p"); p.textContent = box.dataset.none; found.append(p); }
});
box.addEventListener("keydown", e => {
	if (e.key === "Enter") found.querySelector("a")?.click();
	if (e.key === "Escape") { box.value = ""; found.replaceChildren(); }
});
document.addEventListener("click", e => { if (!e.target.closest(".find")) found.replaceChildren(); });

for (const f of document.querySelectorAll(".filter")) f.addEventListener("input", () => {
	const want = plain(f.value.trim());
	for (const row of document.querySelectorAll(f.dataset.rows)) row.hidden = !plain(row.textContent).includes(want);
});
for (const box of document.querySelectorAll(".layers input")) {
	const show = () => document.querySelectorAll(`[data-layer="${box.value}"]`).forEach(p => p.hidden = !box.checked);
	box.addEventListener("change", show);
	show();
}
document.querySelector(".tongue").addEventListener("click", e => { try { localStorage.tongue = e.currentTarget.lang; } catch {} });
