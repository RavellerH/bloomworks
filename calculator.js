const { items, machines, recipes, raw, words } = JSON.parse(document.querySelector("#data").textContent);
const $ = id => document.querySelector(id), chosen = {};
const say = x => (Math.round(x * 100) / 100).toLocaleString(tongue);
const makers = id => Object.keys(recipes).filter(r => recipes[r].out[id]);
const link = (kind, id, name, n) => `<a class="it" href="${kind}/${id}.html"><img src="${root}img/${kind === "items" ? "item_" : ""}${id}.png" alt="" width="30" height="30">${n ?? ""}${name}</a>`;

for (const id of Object.keys(items).filter(id => makers(id).length).sort((a, b) => items[a].localeCompare(items[b]))) $("#what").add(new Option(items[id], id));
const asked = location.hash.slice(1);
$("#what").value = makers(asked).length ? asked : "starlight_tonic";

function work() {
	const quick = 1 + 0.5 * $("#shards").value, twice = $("#sprout").checked ? 2 : 1;
	const need = {}, runs = {}, order = [];
	const want = (id, n, path) => {
		need[id] = (need[id] ?? 0) + n;
		if (id in raw || path.includes(id) || !makers(id).length) return;
		const r = chosen[id] ?? makers(id)[0], per = recipes[r].out[id] * twice;
		runs[id] = (runs[id] ?? 0) + n / per;
		if (order.includes(id)) order.splice(order.indexOf(id), 1);
		order.push(id);
		for (const [i, k] of Object.entries(recipes[r].in)) want(i, n / per * k, [...path, id]);
	};
	want($("#what").value, Math.max(+$("#rate").value || 0, 0), []);
	$("#made").innerHTML = order.map(id => {
		const all = makers(id), r = chosen[id] ?? all[0], v = recipes[r], exact = runs[id] * v.time / 60 / quick;
		const from = r => Object.entries(recipes[r].in).map(([i, k]) => `${k} ${items[i]}`).join(" + ");
		const pick = all.length > 1 ? `<select data-item="${id}" aria-label="${words.recipe} ${items[id]}">${all.map(o => `<option value="${o}"${o === r ? " selected" : ""}>${machines[recipes[o].machine]}: ${from(o)}</option>`).join("")}</select>` : from(r);
		return `<tr><td>${link("items", id, items[id])}</td><td class="n">${say(need[id])}</td><td>${link("machines", v.machine, machines[v.machine], `${Math.ceil(exact - 1e-9)} × `)}</td><td class="n">${say(exact)}</td><td>${pick}</td></tr>`;
	}).join("");
	const bare = Object.keys(need).filter(id => !order.includes(id));
	$("#bare").innerHTML = bare.map(id => {
		const best = raw[id];
		return `<tr><td>${link("items", id, items[id])}</td><td class="n">${say(need[id])}</td><td>${best ? link("machines", best[0], machines[best[0]], `${Math.ceil(need[id] / (best[1] * quick * twice) - 1e-9)} × `) : words.left}</td></tr>`;
	}).join("");
	history.replaceState(null, "", "#" + $("#what").value);
}
for (const id of ["#what", "#rate", "#shards", "#sprout"]) $(id).addEventListener("input", work);
$("#made").addEventListener("change", e => { chosen[e.target.dataset.item] = e.target.value; work(); });
work();
