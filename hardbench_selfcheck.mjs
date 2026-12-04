// Every world loads, its first page renders, and a wrong answer does not pass: the bench's own sanity.
import { HELDOUT } from "./hardbench.mjs";

let bad = 0;
for (const t of HELDOUT) {
  try {
    const b = t.world();
    const page = b.activePage();
    if (!page || !page.title) throw new Error("no active page");
    const v = t.check({ answer: "Je ne sais pas.", answers: ["Je ne sais pas.", "Je ne sais pas."], browser: b });
    if (v.pass) { bad++; console.log("PASSES WITH NOTHING:", t.id); }
  } catch (e) {
    bad++;
    console.log("BROKEN:", t.id, e.message);
  }
}
console.log(HELDOUT.length, "tasks,", bad, "problems");
