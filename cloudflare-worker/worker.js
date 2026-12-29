// Cloudflare Worker reverse proxy (Option A) for mapping a custom domain
// to your InstaBox published port while keeping free-tier auto-wake working.
//
// Set UPSTREAM in wrangler.toml [vars] or update the default below.

export default {
  async fetch(request, env) {
    const upstreamBase =
      env.UPSTREAM_URL || "https://3000-agrmdp776jekg4udnfs6nu3kxu.instabox.tech";

    const incomingUrl = new URL(request.url);
    const upstreamUrl = new URL(upstreamBase);

    upstreamUrl.pathname = incomingUrl.pathname;
    upstreamUrl.search = incomingUrl.search;

    const headers = new Headers(request.headers);
    headers.set("Host", upstreamUrl.host);
    headers.set("X-Forwarded-Host", incomingUrl.host);
    headers.set("X-Forwarded-Proto", incomingUrl.protocol.replace(":", ""));

    const upstreamRequest = new Request(upstreamUrl.toString(), {
      method: request.method,
      headers,
      body:
        request.method === "GET" || request.method === "HEAD"
          ? null
          : request.body,
      redirect: "manual",
    });

    const response = await fetch(upstreamRequest);
    const responseHeaders = new Headers(response.headers);

    // Rewrite Location header if upstream redirects to the instabox domain
    const location = responseHeaders.get("Location");
    if (location && location.startsWith(upstreamBase)) {
      responseHeaders.set(
        "Location",
        location.replace(upstreamBase, `${incomingUrl.protocol}//${incomingUrl.host}`)
      );
    }

    return new Response(response.body, {
      status: response.status,
      statusText: response.statusText,
      headers: responseHeaders,
    });
  },
};
