/**
 * Pages Worker for Stage 1 playable demo.
 *
 * Godot's web engine wasm (~34MB) exceeds Cloudflare Pages' per-file upload
 * limit, so we store pre-gzipped payloads and decompress here. That lets the
 * edge apply a single correct Content-Encoding for browsers instead of
 * double-gzipping a body that already declared Content-Encoding: gzip.
 */
export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    const path = url.pathname;

    if (path === "/play/index.wasm" || path === "/play/index.js") {
      const asset = await env.ASSETS.fetch(request);
      if (!asset.ok) {
        return asset;
      }

      const packed = new Uint8Array(await asset.arrayBuffer());
      const isGzip = packed.length >= 2 && packed[0] === 0x1f && packed[1] === 0x8b;
      let body = packed;

      if (isGzip) {
        const stream = new Blob([packed]).stream().pipeThrough(new DecompressionStream("gzip"));
        body = await new Response(stream).arrayBuffer();
      }

      const headers = new Headers();
      headers.set(
        "Content-Type",
        path.endsWith(".wasm")
          ? "application/wasm"
          : "application/javascript; charset=utf-8"
      );
      headers.set("Cache-Control", "public, max-age=3600");
      headers.set("X-Content-Type-Options", "nosniff");

      return new Response(body, { status: 200, headers });
    }

    return env.ASSETS.fetch(request);
  },
};
