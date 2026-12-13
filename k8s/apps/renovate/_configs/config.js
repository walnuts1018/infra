const crypto = require("crypto");

function base64urlJson(value) {
  return Buffer.from(JSON.stringify(value)).toString("base64url");
}

async function createInstallationToken() {
  const appId = process.env.GITHUB_APP_ID;
  const installationId = process.env.GITHUB_APP_INSTALLATION_ID;
  const privateKey = process.env.GITHUB_APP_PRIVATE_KEY?.replace(/\\n/g, "\n");

  if (!appId) {
    throw new Error("GITHUB_APP_ID is required");
  }

  if (!installationId) {
    throw new Error("GITHUB_APP_INSTALLATION_ID is required");
  }

  if (!privateKey) {
    throw new Error("GITHUB_APP_PRIVATE_KEY is required");
  }

  const now = Math.floor(Date.now() / 1000);

  const header = base64urlJson({
    alg: "RS256",
    typ: "JWT",
  });

  const payload = base64urlJson({
    iat: now - 60,
    exp: now + 600,
    iss: appId,
  });

  const unsignedJwt = `${header}.${payload}`;

  const signature = crypto.createSign("RSA-SHA256").update(unsignedJwt).sign(privateKey, "base64url");

  const jwt = `${unsignedJwt}.${signature}`;

  const response = await fetch(`https://api.github.com/app/installations/${installationId}/access_tokens`, {
    method: "POST",
    headers: {
      Accept: "application/vnd.github+json",
      Authorization: `Bearer ${jwt}`,
      "X-GitHub-Api-Version": "2026-03-10",
      "User-Agent": "self-hosted-renovate",
    },
  });

  if (!response.ok) {
    throw new Error(`Failed to create GitHub App installation token: ${response.status} ${await response.text()}`);
  }

  const data = await response.json();

  if (!data.token) {
    throw new Error("GitHub App installation token response did not include a token");
  }

  return data.token;
}

// Resolve only MCL from the upgraded branch, not the running bot's version.
const updateProject = "mise --locked exec github:manifest-configuration-language/mcl -- mcl update --all --project-dir k8s";
const postUpgradeTasks = {
  executionMode: "branch",
  installTools: { mise: {} },
  commands: [updateProject],
  fileFilters: ["k8s/mcl.lock"],
};

module.exports = async () => {
  const token = await createInstallationToken();

  const ghcrToken = process.env.GHCR_TOKEN;

  if (!ghcrToken) {
    throw new Error("GHCR_TOKEN is required");
  }

  return {
    token,

    allowShellExecutorForPostUpgradeCommands: false,
    allowedCommands: [`^${RegExp.escape(updateProject)}$`],
    customEnvVariables: {
      MISE_SAFE: "1",
      MISE_DATA_DIR: "/cache/mise/data",
      MISE_CACHE_DIR: "/cache/mise/cache",
      MISE_STATE_DIR: "/cache/mise/state",
      TMPDIR: "/tmp/renovate",
    },
    packageRules: [
      {
        matchFileNames: ["k8s/**/*.mcl", "k8s/mcl.toml", "k8s/bootstrap/charts/**/Chart.yaml"],
        postUpgradeTasks,
      },
      {
        // Either member of the MCL toolchain group can lead a branch update.
        matchFileNames: ["mise.toml", "mise.lock", "k8s/bootstrap/charts/argocd/values.yaml"],
        matchPackageNames: ["manifest-configuration-language/mcl", "ghcr.io/manifest-configuration-language/argocd-plugin"],
        postUpgradeTasks,
      },
    ],

    hostRules: [
      {
        hostType: "docker",
        matchHost: "ghcr.io",
        username: "walnuts1018",
        password: ghcrToken,
      },
    ],
  };
};
