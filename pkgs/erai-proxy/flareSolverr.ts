export interface FlareSolverrCookie {
  name: string;
  value: string;
  domain: string;
  path: string;
  expires: number;
  httpOnly: boolean;
  secure: boolean;
  session: boolean;
  sameSite: string;
}

export interface FlareSolverrSolution {
  status: number;
  response?: string;
  url?: string;
  userAgent?: string;
  headers: Record<string, string>;
  cookies: FlareSolverrCookie[];
}

export interface FlareSolverrResponse {
  solution?: FlareSolverrSolution;
  status: string;
  message: string;
  startTimestamp: number;
  endTimestamp: number;
  version: string;
}

export type FlareSolverrResult<R> =
  | {
    type: "ok";
    output: R;
  }
  | { type: "error"; error: string };

export interface FlareSolverr {
  endpoint: URL;
  get(
    url: URL,
    session?: string,
  ): Promise<FlareSolverrResult<FlareSolverrResponse>>;
}

export const defaultFlareSolverr: FlareSolverr = {
  endpoint: new URL(Deno.env.get("FS_URL") ?? "http://127.0.0.1:8191/v1"),
  async get(
    url: URL,
    session?: string,
  ): Promise<FlareSolverrResult<FlareSolverrResponse>> {
    const controller = new AbortController();
    const timeoutId = setTimeout(() => controller.abort(), 65000);

    try {
      const payload: Record<string, unknown> = {
        cmd: "request.get",
        url: url.toString(),
        session_ttl_minutes: 120,
        maxTimeout: 60000,
      };
      if (session !== undefined) {
        payload.session = session;
      }

      const resp = await fetch(this.endpoint, {
        method: "POST",
        headers: { "content-type": "application/json" },
        body: JSON.stringify(payload),
        signal: controller.signal,
      });
      if (!resp.ok) {
        return {
          type: "error",
          error: `Status: ${resp.status}; ${resp.statusText}`,
        };
      }
      const data = (await resp.json()) as FlareSolverrResponse;
      if (data.status !== "ok" || !data.solution?.response) {
        return {
          type: "error",
          error: data.message || `FlareSolverr returned status: ${data.status}`,
        };
      }
      return { type: "ok", output: data };
    } catch (e) {
      const errorMessage = e instanceof Error ? e.message : String(e);
      return { type: "error", error: errorMessage };
    } finally {
      clearTimeout(timeoutId);
    }
  },
};
