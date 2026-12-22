// Typed Jira (REST v3) and Confluence (REST v2, v1 for CQL search) client.
// Reads ATLASSIAN_SITE, ATLASSIAN_EMAIL and ATLASSIAN_API_TOKEN from the environment.
// Credentials are only used to build the auth header and are never logged or put in errors.

export type ADF = { type: string; text?: string; attrs?: Record<string, unknown>; content?: ADF[] };

export type JiraIssue = {
  id: string;
  key: string;
  fields: Record<string, unknown>;
};

export type ConfluencePage = {
  id: string;
  type: string;
  title: string;
  space?: { key: string };
  version: { number: number };
  body: { storage: { value: string; representation: "storage" } };
  _links?: Record<string, string>;
};

export type ConfluenceContent = {
  id: string;
  type: string;
  title: string;
  _links?: Record<string, string>;
};

export class AtlassianError extends Error {
  constructor(
    readonly method: string,
    readonly path: string,
    readonly status: number,
    body: string,
  ) {
    const hint = status === 404 && path.startsWith("/wiki/")
      ? " (Confluence also returns 404 when the credentials are wrong or lack access)"
      : "";
    super(`${method} ${path} -> HTTP ${status}${hint}: ${body.slice(0, 300)}`);
    this.name = "AtlassianError";
  }
}

function env(name: string): string {
  const value = Deno.env.get(name);
  if (!value) throw new Error(`${name} is not set; create ~/.config/atlassian/.env (see the atlassian skill's SKILL.md)`);
  return value;
}

function site(): string {
  return env("ATLASSIAN_SITE").replace(/\/+$/, "");
}

async function request<T>(method: string, path: string, body?: unknown): Promise<T> {
  const auth = btoa(`${env("ATLASSIAN_EMAIL")}:${env("ATLASSIAN_API_TOKEN")}`);
  let res: Response;
  try {
    res = await fetch(`${site()}${path}`, {
      method,
      headers: {
        Authorization: `Basic ${auth}`,
        Accept: "application/json",
        ...(body === undefined ? {} : { "Content-Type": "application/json" }),
      },
      body: body === undefined ? undefined : JSON.stringify(body),
    });
  } catch (err) {
    const cause = err instanceof Error && err.cause instanceof Error ? `: ${err.cause.message}` : "";
    throw new Error(`${method} ${path.split("?")[0]} -> network error${cause}`);
  }
  const text = await res.text();
  // Jira answers bad credentials as an anonymous request (empty 200 or 404); report them as 401.
  if (/AUTHENTICATED_FAILED|AUTHENTICATION_DENIED/.test(res.headers.get("x-seraph-loginreason") ?? "")) {
    throw new AtlassianError(method, path.split("?")[0], 401, "authentication failed; check ATLASSIAN_EMAIL and ATLASSIAN_API_TOKEN");
  }
  // Strip the query so error messages stay short; it never holds credentials.
  if (!res.ok) throw new AtlassianError(method, path.split("?")[0], res.status, text);
  return (text ? JSON.parse(text) : undefined) as T;
}

// ---------------------------------------------------------------- Jira

/** Search issues with JQL, following nextPageToken until `max` issues (default 50) are collected. */
export async function searchIssues(
  jql: string,
  opts: { fields?: string[]; max?: number } = {},
): Promise<JiraIssue[]> {
  const max = opts.max ?? 50;
  const fields = opts.fields ?? ["summary", "status"];
  const issues: JiraIssue[] = [];
  let nextPageToken: string | undefined;
  while (issues.length < max) {
    const page = await request<{ issues: JiraIssue[]; nextPageToken?: string; isLast?: boolean }>(
      "POST",
      "/rest/api/3/search/jql",
      { jql, fields, maxResults: Math.min(100, max - issues.length), nextPageToken },
    );
    issues.push(...page.issues);
    nextPageToken = page.nextPageToken;
    if (page.isLast || !nextPageToken || page.issues.length === 0) break;
  }
  return issues.slice(0, max);
}

/** Get one issue. Without `fields`, Jira returns all navigable fields. */
export function getIssue(key: string, fields?: string[]): Promise<JiraIssue> {
  const query = fields ? `?fields=${encodeURIComponent(fields.join(","))}` : "";
  return request("GET", `/rest/api/3/issue/${encodeURIComponent(key)}${query}`);
}

/** Add a plain-text comment (converted to ADF). Returns the new comment id. */
export async function addComment(key: string, text: string): Promise<string> {
  const res = await request<{ id: string }>(
    "POST",
    `/rest/api/3/issue/${encodeURIComponent(key)}/comment`,
    { body: textToAdf(text) },
  );
  return res.id;
}

/** Move an issue through the transition whose name (or target status name) matches, case-insensitive. */
export async function transition(key: string, name: string): Promise<void> {
  const path = `/rest/api/3/issue/${encodeURIComponent(key)}/transitions`;
  const { transitions } = await request<{ transitions: { id: string; name: string; to?: { name: string } }[] }>(
    "GET",
    path,
  );
  const wanted = name.toLowerCase();
  const match = transitions.find((t) => t.name.toLowerCase() === wanted) ??
    transitions.find((t) => t.to?.name.toLowerCase() === wanted);
  if (!match) {
    throw new Error(`No transition "${name}" on ${key}; available: ${transitions.map((t) => t.name).join(", ")}`);
  }
  await request("POST", path, { transition: { id: match.id } });
}

/** Create an issue. `description` is plain text; `assignee` is an Atlassian account id. Returns the new key. */
export async function createIssue(input: {
  project: string;
  type: string;
  summary: string;
  description?: string;
  assignee?: string;
}): Promise<string> {
  const fields: Record<string, unknown> = {
    project: { key: input.project },
    issuetype: { name: input.type },
    summary: input.summary,
  };
  if (input.description) fields.description = textToAdf(input.description);
  if (input.assignee) fields.assignee = { accountId: input.assignee };
  const res = await request<{ key: string }>("POST", "/rest/api/3/issue", { fields });
  return res.key;
}

/** Set fields on an issue, e.g. `{ summary: "New", labels: ["x"] }`. Rich-text fields need ADF (see textToAdf). */
export async function editIssue(key: string, fields: Record<string, unknown>): Promise<void> {
  await request("PUT", `/rest/api/3/issue/${encodeURIComponent(key)}`, { fields });
}

/** Flatten an ADF document (descriptions, comments) to plain text. */
export function adfToText(adf: unknown): string {
  if (adf === null || adf === undefined) return "";
  if (typeof adf === "string") return adf;
  const node = adf as ADF;
  const inner = (sep = "") => (node.content ?? []).map(adfToText).join(sep);
  switch (node.type) {
    case "text":
      return node.text ?? "";
    case "hardBreak":
      return "\n";
    case "mention":
      return String(node.attrs?.text ?? "@user");
    case "emoji":
      return String(node.attrs?.shortName ?? "");
    case "inlineCard":
    case "blockCard":
      return String(node.attrs?.url ?? "");
    case "listItem":
      return `- ${inner().trim()}\n`;
    case "paragraph":
    case "heading":
    case "codeBlock":
    case "blockquote":
    case "rule":
      return `${inner()}\n`;
    case "tableRow":
      return `${(node.content ?? []).map((c) => adfToText(c).trim()).join(" | ")}\n`;
    default:
      return inner();
  }
}

/** Build a simple ADF document: blank lines separate paragraphs, single newlines become line breaks. */
export function textToAdf(text: string): ADF {
  const paragraphs = text.split(/\n\s*\n/).map((para): ADF => ({
    type: "paragraph",
    content: para.split("\n").flatMap((line, i): ADF[] =>
      i === 0 ? [{ type: "text", text: line }] : [{ type: "hardBreak" }, { type: "text", text: line }]
    ).filter((n) => n.type !== "text" || n.text),
  }));
  return { type: "doc", attrs: { version: 1 }, content: paragraphs } as ADF;
}

// ---------------------------------------------------------- Confluence

type PageV2 = Omit<ConfluencePage, "type" | "space"> & { spaceId: string };

/** v2 pages carry only a space id; add the key and the type so callers get the same shape as search results. */
async function toPage(page: PageV2): Promise<ConfluencePage> {
  const space = await request<{ key: string }>("GET", `/wiki/api/v2/spaces/${encodeURIComponent(page.spaceId)}`);
  return { ...page, type: "page", space: { key: space.key } };
}

/** Get a page with its storage-format body and version. Pages only, not blog posts. */
export async function getPage(id: string): Promise<ConfluencePage> {
  return toPage(await request<PageV2>("GET", `/wiki/api/v2/pages/${encodeURIComponent(id)}?body-format=storage`));
}

/** Next page of a listing: v1 links are relative to /wiki, v2 links already include it. */
function nextPath(links?: { next?: string }): string | undefined {
  if (!links?.next) return undefined;
  return links.next.startsWith("/wiki/") ? links.next : `/wiki${links.next}`;
}

/** Search content with CQL, following pagination until `max` results (default 50). */
export async function searchCql(cql: string, max = 50): Promise<ConfluenceContent[]> {
  const results: ConfluenceContent[] = [];
  let path: string | undefined = `/wiki/rest/api/content/search?cql=${encodeURIComponent(cql)}&limit=${
    Math.min(100, max)
  }`;
  while (path && results.length < max) {
    const page: { results: ConfluenceContent[]; _links?: { next?: string } } = await request("GET", path);
    results.push(...page.results);
    path = nextPath(page._links);
  }
  return results.slice(0, max);
}

/** List all direct child pages of a page. */
export async function getChildren(id: string): Promise<ConfluenceContent[]> {
  const results: ConfluenceContent[] = [];
  let path: string | undefined = `/wiki/api/v2/pages/${encodeURIComponent(id)}/direct-children?limit=100`;
  while (path) {
    const page: { results: ConfluenceContent[]; _links?: { next?: string } } = await request("GET", path);
    results.push(...page.results.filter((r) => r.type === "page"));
    path = nextPath(page._links);
  }
  return results;
}

/** Create a page from storage-format XHTML. Returns the new page. */
export async function createPage(input: {
  space: string;
  parentId?: string;
  title: string;
  storage: string;
}): Promise<ConfluencePage> {
  const { results } = await request<{ results: { id: string }[] }>(
    "GET",
    `/wiki/api/v2/spaces?keys=${encodeURIComponent(input.space)}`,
  );
  if (!results.length) throw new Error(`No Confluence space with key "${input.space}"`);
  const page = await request<PageV2>("POST", "/wiki/api/v2/pages", {
    spaceId: results[0].id,
    status: "current",
    title: input.title,
    ...(input.parentId ? { parentId: input.parentId } : {}),
    body: { representation: "storage", value: input.storage },
  });
  return toPage(page);
}

/** Replace a page's body, bumping the version. Keeps the current title unless one is given. */
export async function updatePage(id: string, storage: string, title?: string): Promise<ConfluencePage> {
  const current = await getPage(id);
  const page = await request<PageV2>("PUT", `/wiki/api/v2/pages/${encodeURIComponent(id)}`, {
    id,
    status: "current",
    title: title ?? current.title,
    version: { number: current.version.number + 1 },
    body: { representation: "storage", value: storage },
  });
  return toPage(page);
}
