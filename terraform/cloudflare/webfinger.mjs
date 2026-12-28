const issuer = {
  rel: "http://openid.net/specs/connect/1.0/issuer",
  href: "https://id.meyleh.me",
};

export default {
  fetch(request) {
    const { origin, pathname, searchParams } = new URL(request.url);
    if (origin !== "https://meyleh.me" || pathname !== "/.well-known/webfinger") {
      return new Response(null, { status: 404 });
    }
    if (request.method !== "GET") {
      return new Response(null, { status: 405, headers: { Allow: "GET" } });
    }

    // Discover the issuer for the domain without revealing which users exist.
    const resources = searchParams.getAll("resource");
    if (resources.length !== 1) return new Response(null, { status: 400 });
    const subject = resources[0];
    if (!/^acct:[^@\s/?#]+@meyleh\.me$/i.test(subject)) {
      return new Response(null, { status: 404 });
    }

    const rels = searchParams.getAll("rel");
    const links = !rels.length || rels.includes(issuer.rel) ? [issuer] : [];
    return Response.json({ subject, links }, {
      headers: {
        "Content-Type": "application/jrd+json",
        "Access-Control-Allow-Origin": "*",
      },
    });
  },
};
