import { guardedProviderFetch, isThrottle, verifiedOwner } from "../functions/_shared/provider_guard.js";

function check(value) {
  if (!value) throw new Error("Unexpected guard behavior");
}

async function rejects(action, code) {
  try {
    await action();
  } catch (error) {
    check(error.message === code);
    return;
  }
  throw new Error("Expected rejection: " + code);
}

Deno.test("only authenticated non-anonymous identities pass", async () => {
  const user = { id: "owner", is_anonymous: false };
  const valid = async () => ({ data: { user } });
  check(await verifiedOwner("", valid) === null);
  check(await verifiedOwner("Bearer fixture", valid) === "owner");
  check(await verifiedOwner("Bearer fixture", async () => { throw new Error(); }) === null);
  check(await verifiedOwner("Bearer fixture", async () => ({ data: { user }, error: {} })) === null);
  user.is_anonymous = true;
  check(await verifiedOwner("Bearer fixture", valid) === null);
});

Deno.test("each provider call reserves first, one analysis per request", async () => {
  const events = [];
  const send = guardedProviderFetch("owner", async (owner, first) => {
    events.push([owner, first]);
    return { data: "OK" };
  }, async (url) => {
    events.push(url);
    return { status: 200 };
  });
  for (const path of ["search", "extract", "generate"]) await send(path, {});
  check(JSON.stringify(events) === JSON.stringify([
    ["owner", true], "search", ["owner", false], "extract", ["owner", false], "generate",
  ]));
});

Deno.test("denials and quota service failures never send", async () => {
  let calls = 0;
  for (const [reserve, code] of [
    [async () => ({ data: "USER_LIMIT" }), "USER_LIMIT"],
    [async () => ({ data: "SHARED_LIMIT" }), "SHARED_LIMIT"],
    [async () => ({ data: "OK", error: {} }), "QUOTA_UNAVAILABLE"],
    [async () => null, "QUOTA_UNAVAILABLE"],
    [async () => { throw new Error(); }, "QUOTA_UNAVAILABLE"],
  ]) {
    const send = guardedProviderFetch("owner", reserve, () => { calls++; });
    await rejects(() => send("generate", {}), code);
  }
  check(calls === 0);
});

Deno.test("shared quota can stop fallback and upstream throttling propagates", async () => {
  let calls = 0;
  const send = guardedProviderFetch("owner",
    async (_, first) => ({ data: first ? "OK" : "SHARED_LIMIT" }),
    async () => { calls++; return { status: 200 }; });
  await send("extract", {});
  await rejects(() => send("search", {}), "SHARED_LIMIT");
  check(calls === 1);
  const limited = guardedProviderFetch("owner", async () => ({ data: "OK" }),
    async () => ({ status: 429 }));
  await rejects(() => limited("generate", {}), "RATE_LIMITED");
  check(["RATE_LIMITED", "USER_LIMIT", "SHARED_LIMIT"].every(isThrottle));
});
