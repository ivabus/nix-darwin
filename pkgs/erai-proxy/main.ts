import { defaultFlareSolverr, FlareSolverr } from "./flareSolverr.ts";

export function createHandler(
  flareSolverr: FlareSolverr,
  targetUrl: URL,
  session_id?: string,
) {
  return async function handler(req: Request): Promise<Response> {
    const url = new URL(req.url);

    if (url.pathname !== "/feed") {
      return Response.json({ error: "Not Found" }, { status: 404 });
    }
    if (req.method !== "GET") {
      return Response.json({ error: "Method Not Allowed" }, { status: 405 });
    }

    const resp = await flareSolverr.get(targetUrl, session_id);
    if (resp.type === "ok") {
      const raw = resp.output?.solution?.response || "";
      const match = raw.match(/(<\?xml.*?<\/rss>|<rss.*?<\/rss>)/si);
      if (!match) {
        return Response.json(
          { error: "Upstream response did not contain a valid RSS feed" },
          { status: 502 },
        );
      }

      let clean_xml = match[0];
      if (!clean_xml.trim().startsWith("<?xml")) {
        const xml_prelude = '<?xml version="1.0" encoding="UTF-8"?>\n';
        clean_xml = xml_prelude + clean_xml;
      }

      return new Response(clean_xml, {
        headers: { "content-type": "application/rss+xml; charset=utf-8" },
      });
    } else {
      return Response.json({ error: resp.error }, { status: 502 });
    }
  };
}

if (import.meta.main) {
  const rawTargetUrl = Deno.env.get("TARGET_URL");
  if (!rawTargetUrl) {
    console.error("TARGET_URL environment variable is required");
    Deno.exit(1);
  }
  const targetUrl = new URL(rawTargetUrl);

  const handler = createHandler(defaultFlareSolverr, targetUrl, "erai-rss");
  const server = Deno.serve(
    {
      hostname: Deno.env.get("HOST") ?? "127.0.0.1",
      port: Number(Deno.env.get("PORT") ?? 5000),
    },
    handler,
  );

  const shutdown = async () => {
    console.log("shutting down");
    await server.shutdown();
  };
  Deno.addSignalListener("SIGINT", shutdown);
  Deno.addSignalListener("SIGTERM", shutdown);
}
