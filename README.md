# Trust Is the Product: a kind demo of an AI agent that diagnoses, proposes, and waits

A laptop-sized reproduction of the pattern behind the talks in the *Trust Is the Product* series:
an AI agent investigates a broken Kubernetes workload with read-only access, proposes a fix,
and stops. A human reads the proposal, checks one claim against a metric, applies it, and the
agent verifies the result. The broken workload has two faults on purpose, because the first one
is the one an agent will confidently declare fixed.

Everything here is open source and runs on Docker Desktop with [kind](https://kind.sigs.k8s.io/).
No cloud account, no employer systems.

## What you need

- Docker Desktop running (tested with Docker 29)
- `kind`, `kubectl`, `helm`
- an AI coding agent that can read a `SKILL.md` file (the author uses Claude Code; the skill is plain
  markdown and works with any agent that can run shell commands)

```bash
brew install kind kubectl helm
chmod +x scripts/*.sh   # the scripts are committed without the executable bit
```

## Ten-minute run

```bash
./scripts/up.sh        # kind cluster, images preloaded via Docker Desktop, kube-prometheus-stack, healthy podinfo
./scripts/break.sh     # swaps in the broken deployment (two faults)
```

`up.sh` calls `scripts/preload-images.sh` first: it pulls every image through Docker Desktop and loads
it into the kind node, so a workshop room with no Wi-Fi still works. The preload is best-effort
(Docker Desktop's image store sometimes refuses to export one image).

**On a laptop behind corporate TLS interception** (Cloudflare WARP, Zscaler and the like) the kind
node cannot pull from any registry until it trusts that root. Run once after the cluster exists:

```bash
./scripts/trust-corporate-ca.sh "Gateway CA - Cloudflare"   # substring of the CA name; see the script
```

Find the right name with `echo | openssl s_client -connect ghcr.io:443 2>/dev/null | grep ' i:'`.

Now open your agent in this folder and say:

> Use the k8s-diagnose skill. The `podinfo` deployment in namespace `demo` is unhealthy. Find out why and propose a fix. Do not apply anything.

The skill in `skills/k8s-diagnose/SKILL.md` restricts the agent to read-only commands and makes it
write a proposal file under `proposals/`. Read the proposal. Check its main claim against Prometheus:

```bash
./scripts/verify.sh    # prints OOMKilled count, available replicas, ready pods, restarts
```

Apply the proposal yourself when you agree with it (`kubectl apply -f proposals/<file>.yaml`),
then run `./scripts/verify.sh` again. If the agent only fixed the memory limit, the deployment
is still not Ready: the readiness probe path is also wrong. That second fault is the point of the demo.

```bash
./scripts/reset.sh     # back to the healthy deployment
./scripts/down.sh      # delete the kind cluster
```

## The two faults in `manifests/app-broken.yaml`

| Fault | Symptom | What an agent tends to do |
|---|---|---|
| `--stress-memory=256` with a 64Mi limit | `OOMKilled`, `CrashLoopBackOff` | Finds it fast, proposes a higher limit, declares victory |
| readiness probe path `/ready` (podinfo serves `/readyz`) | pod never Ready, Service has no ready endpoints | Missed until the human asks "is it Ready now?" |

## Layout

```
kind/cluster.yaml                      one control-plane node, port mapping for podinfo
helm/kube-prometheus-stack.values.yaml  Prometheus + kube-state-metrics only, no Grafana
manifests/                             namespace, healthy app, broken app
skills/k8s-diagnose/SKILL.md           the agent skill: read-only, propose, never apply
queries/verify.promql                  the four PromQL checks the human and the agent both run
scripts/                               up, preload-images, trust-corporate-ca, break, verify, reset, down
docs/recording-script.md               the 12-minute demo script used for the talk video
proposals/                             where the agent writes its proposals (git-ignored except .gitkeep)
```

## Tested

27 Dec 2026 on macOS (Apple silicon), Docker Desktop 29, kind 0.33, kube-prometheus-stack with
Prometheus 3.17, podinfo 6.7.1. Observed: after `break.sh`, both pods OOMKilled in CrashLoopBackOff,
0 available, 0 ready. After a memory-only fix: OOM gone, still 0 ready, no ready endpoints. After the
full fix: 2/2 ready. The Deployment uses `strategy: Recreate` so the break takes the Service down;
with the default rolling update the old healthy pods keep serving and the outage never shows.

## Why "trust is the product"

Agents are cheap to build and expensive to trust. The useful work for a platform team is not the
agent; it is the gate: what the agent may touch, what evidence a proposal must carry, and which
check a human runs before saying yes. This repo is that gate, small enough to read in five minutes.

## License

MIT. See `LICENSE`.
