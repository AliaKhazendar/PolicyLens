// Only a server-verified, non-anonymous Supabase identity can own an analysis.
export async function verifiedOwner(authorization, getUser) {
  const match = /^Bearer +([^\s]+)$/i.exec(authorization);
  if (!match) return null;
  try {
    const { data, error } = await getUser(match[1]);
    const user = data?.user;
    return !error && user?.is_anonymous === false && user.id ? user.id : null;
  } catch {
    return null;
  }
}

// One instance per incoming analysis. Each send reserves a shared call.
// A failed or ambiguous reservation stops this analysis, including fallback.
export function guardedProviderFetch(owner, reserve, send) {
  let first = true;
  return async (url, options) => {
    if (!owner) throw new Error("AUTH_REQUIRED");
    let result;
    try {
      result = await reserve(owner, first);
    } catch {
      throw new Error("QUOTA_UNAVAILABLE");
    }
    if (result?.error) throw new Error("QUOTA_UNAVAILABLE");
    const code = result?.data;
    if (code === "USER_LIMIT" || code === "SHARED_LIMIT") throw new Error(code);
    if (code !== "OK") throw new Error("QUOTA_UNAVAILABLE");
    first = false;
    const response = await send(url, { ...options, redirect: "error" });
    if (response.status === 429) throw new Error("RATE_LIMITED");
    return response;
  };
}

export function isThrottle(code) {
  return ["USER_LIMIT", "SHARED_LIMIT", "RATE_LIMITED"].includes(code);
}
