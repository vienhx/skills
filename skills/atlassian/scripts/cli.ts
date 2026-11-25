// Read-only CLI over client.ts. Full data goes to --out; stdout gets a count and a short table.
import { adfToText, getIssue, getPage, type JiraIssue, searchCql, searchIssues } from "./client.ts";

const usage = `usage:
  atl jira search "<jql>" [--fields summary,status] [--max N] [--out f.jsonl]
  atl jira get <KEY> [--out f.json]
  atl confluence get <id> [--out page.html|page.json]
  atl confluence search "<cql>" [--max N] [--out f.jsonl]
  atl host`;

const tableRows = 20;

function parse(args: string[]): { positional: string[]; flags: Record<string, string> } {
  const positional: string[] = [];
  const flags: Record<string, string> = {};
  for (let i = 0; i < args.length; i++) {
    if (args[i].startsWith("--")) {
      const value = args[i + 1];
      if (value === undefined) throw new Error(`${args[i]} needs a value`);
      flags[args[i].slice(2)] = value;
      i++;
    } else positional.push(args[i]);
  }
  return { positional, flags };
}

function cell(value: unknown, width: number): string {
  const text = String(value ?? "").replace(/\s+/g, " ");
  return text.length > width ? `${text.slice(0, width - 1)}~` : text;
}

function fieldText(value: unknown): string {
  if (value === null || value === undefined) return "";
  if (typeof value !== "object") return String(value);
  const v = value as Record<string, unknown>;
  if (v.type === "doc") return adfToText(v);
  return String(v.displayName ?? v.name ?? v.value ?? v.key ?? JSON.stringify(value));
}

function printTable(header: string[], rows: string[][], total: number) {
  console.log(header.join(" | "));
  for (const row of rows.slice(0, tableRows)) console.log(row.join(" | "));
  if (total > tableRows) console.log(`... ${total - tableRows} more`);
}

async function write(path: string | undefined, content: string) {
  if (!path) return;
  await Deno.writeTextFile(path, content);
  console.log(`wrote ${path} (${content.length} chars)`);
}

async function jiraSearch(jql: string, flags: Record<string, string>) {
  const fields = (flags.fields ?? "summary,status").split(",").map((f) => f.trim()).filter(Boolean);
  const issues = await searchIssues(jql, { fields, max: flags.max ? Number(flags.max) : undefined });
  console.log(`${issues.length} issues`);
  printTable(
    ["key", ...fields],
    issues.map((i: JiraIssue) => [i.key, ...fields.map((f) => cell(fieldText(i.fields[f]), 60))]),
    issues.length,
  );
  await write(flags.out, issues.map((i) => JSON.stringify(i)).join("\n") + (issues.length ? "\n" : ""));
}

async function jiraGet(key: string, flags: Record<string, string>) {
  const issue = await getIssue(key);
  const f = issue.fields;
  console.log(`${issue.key}: ${fieldText(f.summary)}`);
  console.log(`type: ${fieldText(f.issuetype)}  status: ${fieldText(f.status)}  assignee: ${fieldText(f.assignee) || "-"}`);
  const description = adfToText(f.description).trim().split("\n").filter((l) => l.trim());
  if (description.length) {
    console.log("description:");
    for (const line of description.slice(0, 5)) console.log(`  ${cell(line, 120)}`);
    if (description.length > 5) console.log(`  ... ${description.length - 5} more lines`);
  }
  await write(flags.out, JSON.stringify(issue, null, 2) + "\n");
}

async function confluenceGet(id: string, flags: Record<string, string>) {
  const page = await getPage(id);
  const storage = page.body.storage.value;
  console.log(`${page.id}: ${page.title}`);
  console.log(`space: ${page.space?.key ?? "-"}  version: ${page.version.number}  storage: ${storage.length} chars`);
  // A .json target gets the full page object; anything else gets the storage-format body.
  await write(flags.out, flags.out?.endsWith(".json") ? JSON.stringify(page, null, 2) + "\n" : storage);
}

async function confluenceSearch(cql: string, flags: Record<string, string>) {
  const results = await searchCql(cql, flags.max ? Number(flags.max) : undefined);
  console.log(`${results.length} results`);
  printTable(["id", "type", "title"], results.map((r) => [r.id, r.type, cell(r.title, 80)]), results.length);
  await write(flags.out, results.map((r) => JSON.stringify(r)).join("\n") + (results.length ? "\n" : ""));
}

async function main() {
  const { positional, flags } = parse(Deno.args);
  const [area, command, arg] = positional;
  if (!arg) throw new Error(usage);
  if (area === "jira" && command === "search") return await jiraSearch(arg, flags);
  if (area === "jira" && command === "get") return await jiraGet(arg, flags);
  if (area === "confluence" && command === "get") return await confluenceGet(arg, flags);
  if (area === "confluence" && command === "search") return await confluenceSearch(arg, flags);
  throw new Error(usage);
}

try {
  await main();
} catch (err) {
  console.error(err instanceof Error ? err.message : String(err));
  Deno.exit(1);
}
