# Getting started

This is the quick path. The [Install](install/index.md) pages have the details for each platform, and
[Troubleshooting](troubleshooting.md) covers common failures.

## 1. Install `mira`

The course needs `mira` (mira-lab-core) **v0.3.0 or later**. Releases carry `linux_amd64`, `linux_arm64` and
`darwin_arm64` archives, `checksums.txt` and a cosign signature of it. The example is macOS on Apple Silicon; set
`os` and `arch` for your machine. Verifying the signature needs cosign.

```sh
v=0.3.0 os=darwin arch=arm64
base=https://github.com/mirastacklabs-ai/mira-lab-core/releases/download/v$v
curl -fLO "$base/mira_${v}_${os}_${arch}.tar.gz"
curl -fLO "$base/checksums.txt"
curl -fLO "$base/checksums.txt.sigstore.json"
cosign verify-blob --bundle checksums.txt.sigstore.json \
  --certificate-identity "https://github.com/mirastacklabs-ai/mira-lab-core/.github/workflows/release.yml@refs/tags/v$v" \
  --certificate-oidc-issuer https://token.actions.githubusercontent.com checksums.txt
shasum -a 256 --ignore-missing -c checksums.txt   # Linux: sha256sum --ignore-missing -c checksums.txt
tar -xzf "mira_${v}_${os}_${arch}.tar.gz" mira
```

Put `mira` somewhere on your `PATH`.

## 2. Add the course

```sh
mira course add compute
```

## 3. Create the lab VM (macOS)

```sh
mira vm up
```

This creates a Colima profile named `mira-lab`, with the docker context `colima-mira-lab`. `mira` picks that context
by default once it exists. On Linux, skip this step: the labs run on your own Docker.

## 4. Run your first lab

```sh
mira lab start compute/m1
mira lab check            # run the automatic checks
mira lab hint             # reveal the next hint for the first failing check
mira lab status           # the active lab and its containers
mira lab reset            # redeploy the lab from scratch
mira lab stop             # destroy the lab
```

Only one lab is active per docker context. Each lab's task sheet is in the [lab pages](labs/index.md).

## 5. Open a shell on the lab node

On macOS, plain `docker` needs the context:

```sh
docker --context colima-mira-lab exec -it clab-mira-compute-m1-process-lifecycle-node bash
```

On Linux:

```sh
docker exec -it clab-mira-compute-m1-process-lifecycle-node bash
```

The container name is `clab-mira-compute-<lab id>-node`; the lab ids are on the [labs page](labs/index.md).

## 6. Use the panel

```sh
mira lab panel            # tasks, checks and hints in the browser, on 127.0.0.1:13100
```

See [Lab panel](gui/panel.md) and [Telemetry and dashboards](gui/grafana.md).

## 7. Learn with the tutor

If you use an MCP-capable AI assistant, `mira mcp` can turn it into a lab instructor that follows your progress.
See [AI tutor](tutor.md).

## 8. Tear down

```sh
mira lab stop
mira vm down              # macOS: stop the lab VM when you are done
```
