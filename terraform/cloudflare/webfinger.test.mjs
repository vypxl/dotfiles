import assert from "node:assert/strict";
import test from "node:test";
import worker from "./webfinger.mjs";

const endpoint = "https://meyleh.me/.well-known/webfinger";
const rel = "http://openid.net/specs/connect/1.0/issuer";
const subject = "acct:user@meyleh.me";
const lookup = `${endpoint}?resource=${encodeURIComponent(subject)}`;
const get = (url) => worker.fetch(new Request(url));

test("OIDC discovery with and without a relation filter", async () => {
  for (const url of [lookup, `${lookup}&rel=${encodeURIComponent(rel)}`]) {
    const response = get(url);
    assert.equal(response.status, 200);
    assert.equal(response.headers.get("Content-Type"), "application/jrd+json");
    assert.deepEqual(await response.json(), {
      subject, links: [{ rel, href: "https://id.meyleh.me" }],
    });
  }
  assert.deepEqual((await get(`${lookup}&rel=other`).json()).links, []);
});

test("rejects other origins, paths, methods and unrelated accounts", () => {
  assert.equal(get("https://meyleh.me/").status, 404);
  assert.equal(get(lookup.replace("meyleh.me", "example.org")).status, 404);
  assert.equal(get(endpoint).status, 400);
  assert.equal(get(`${lookup}&resource=${subject}`).status, 400);
  assert.equal(get(`${endpoint}?resource=acct:user@meyleh.me.example.org`).status, 404);
  assert.equal(worker.fetch(new Request(lookup, { method: "POST" })).status, 405);
});
