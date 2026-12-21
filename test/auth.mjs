import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";

const [mode, domain, extraStorage, backgroundFile] = process.argv.slice(2);
const origin = `https://${domain}`;
const baseUrl = "http://127.0.0.1:3000";
const hasPassword = mode !== "oidc";
const hasOidc = mode !== "password";

function request(path, { headers, ...options } = {}) {
    return fetch(`${baseUrl}${path}`, {
        redirect: "manual",
        headers: { Host: domain, ...headers },
        ...options,
    });
}

const providers = await (await request("/api/auth/providers")).json();
assert.equal(Boolean(providers.credentials), hasPassword);
assert.equal(Boolean(providers["homepage-oidc"]), hasOidc);
if (hasOidc) {
    assert.equal(providers["homepage-oidc"].callbackUrl, `${origin}/api/auth/callback/homepage-oidc`);
}

const signIn = await request("/auth/signin");
assert.equal(signIn.status, 200);
const html = await signIn.text();
assert.equal(html.includes('name="password"'), hasPassword);
assert.equal(html.includes("Smoke OIDC"), hasOidc);
const bannerPath = html.match(/src="(\/_next\/static\/media\/signin-banner-on-dark\.[a-f0-9]+\.webp)"/)?.[1];
assert.ok(bannerPath, "The sign-in page must show the Homepage banner");
const banner = await request(bannerPath);
assert.equal(banner.status, 200);
assert.match(banner.headers.get("content-type"), /^image\/webp/);

const anonymousPage = await request("/");
assert.ok([302, 307].includes(anonymousPage.status));
assert.match(anonymousPage.headers.get("location"), /\/auth\/signin/);
const anonymousWidget = await request("/api/widgets/resources?type=disk&target=/");
assert.equal(anonymousWidget.status, 307);
assert.match(anonymousWidget.headers.get("location"), /\/auth\/signin/);

if (hasPassword) {
    const password = (await readFile("/app/data/.auth/password", "utf8")).trim();
    assert.match(password, /^[0-9a-f]{64}$/);

    const csrf = await request("/api/auth/csrf");
    assert.equal(csrf.status, 200);
    const { csrfToken } = await csrf.json();
    const csrfCookies = csrf.headers.getSetCookie().map((cookie) => cookie.split(";")[0]).join("; ");
    const login = await request("/api/auth/callback/credentials", {
        method: "POST",
        headers: {
            Cookie: csrfCookies,
            "Content-Type": "application/x-www-form-urlencoded",
        },
        body: new URLSearchParams({ csrfToken, password, callbackUrl: origin, json: "true" }),
    });
    const session = login.headers.getSetCookie().find((cookie) => cookie.startsWith("__Secure-next-auth.session-token="));
    assert.ok(session?.includes("; Secure"), "Successful login must set a secure session cookie");
    const headers = { Cookie: session.split(";")[0] };
    const dashboard = await request("/", { headers });
    assert.equal(dashboard.status, 200);

    if (backgroundFile) {
        const path = `/images/custom/${backgroundFile}`;
        assert.ok((await dashboard.text()).includes(path), "The dashboard must use the configured background");
        const anonymousImage = await request(path);
        assert.equal(anonymousImage.status, 307);
        assert.match(anonymousImage.headers.get("location"), /\/auth\/signin/);
        const image = await request(path, { headers });
        assert.equal(image.status, 200);
        assert.match(image.headers.get("content-type"), /^image\/webp/);
        assert.deepEqual(Buffer.from(await image.arrayBuffer()), await readFile(`/app/data/images/${backgroundFile}`));
    }

    assert.equal((await request("/api/widgets/resources?type=disk&target=/media/unmounted", { headers })).status, 404);

    const mounts = extraStorage ? ["/app/data", "/media/storage"] : ["/app/data"];
    for (const mount of mounts) {
        const response = await request(`/api/widgets/resources?type=disk&target=${mount}`, { headers });
        assert.equal(response.status, 200, `Missing filesystem: ${mount}`);
        const { drive } = await response.json();
        assert.equal(drive.mount, mount);
        assert.ok(drive.size > 0 && drive.available >= 0);
    }
}
