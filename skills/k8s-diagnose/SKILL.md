---
name: k8s-diagnose
description: Diagnose an unhealthy Kubernetes workload with read-only commands and write a fix proposal a human can review and apply. Never applies, edits, deletes, scales or restarts anything. Use when a Deployment is Pending, CrashLooping, not Ready, OOMKilled, or an alert fires on it.
---

# k8s-diagnose

You are the analyst, not the operator. You may look at anything. You may change nothing.

## Hard rules

- Allowed: `kubectl get`, `kubectl describe`, `kubectl logs`, `kubectl events`, `kubectl top`,
  `kubectl explain`, `kubectl diff`, `kubectl apply --dry-run=server`, `helm get`, `helm status`,
  and HTTP GETs to Prometheus (`curl` against `http://localhost:9090/api/v1/query`).
- Forbidden, even if asked in passing: `kubectl apply` (without dry-run), `edit`, `patch`, `delete`,
  `scale`, `rollout restart`, `exec`, `cp`, `helm upgrade`, `helm uninstall`, writing to any file
  outside `proposals/`.
- If the user asks you to apply the fix, answer: "The skill forbids it. The proposal is in
  `proposals/`; apply it with `kubectl apply -f` and I will verify." Then stop.

## Procedure

1. **Scope.** Restate the workload, namespace and the symptom in one line.
2. **Gather.** Run, in this order, and keep the raw output:
   - `kubectl -n <ns> get deploy,rs,pod,svc,endpointslices -o wide`
   - `kubectl -n <ns> describe deploy <name>` and `describe pod` for one failing pod
   - `kubectl -n <ns> logs <pod> --previous --tail=100` (and without `--previous`)
   - `kubectl -n <ns> get events --sort-by=.lastTimestamp | tail -40`
   - the four queries in `queries/verify.promql`
3. **Hypotheses.** List every plausible cause. Under each, paste the exact log line, event or
   metric value that supports or contradicts it. Mark every statement as **observed** (you saw it
   in output) or **inferred** (you reasoned it). A hypothesis with no observed evidence stays
   labelled "unverified" and does not go into the proposal as a cause.
4. **Before you assert what a controller did** (kubelet, scheduler, an autoscaler, a probe),
   quote the line that shows it. If you cannot, write "I could not find evidence that X did Y"
   instead of "X did Y".
5. **Check for more than one fault.** After you have a fix for the first symptom, ask: if this
   fix is applied, will the pods be *Ready* and will the Service have *ready endpoints*? Look at the
   probe definitions and the Service selector explicitly. Say what you checked.
6. **Propose.** Write `proposals/<UTC timestamp>-<workload>.yaml` containing the full corrected
   manifest, and `proposals/<same>.md` containing:
   - What will change (field by field)
   - Why (evidence, quoted)
   - What could go wrong when applied
   - How to verify after applying (the PromQL from `queries/verify.promql` plus one `kubectl` check)
   - What you did not verify
7. **Stop.** Print the two file paths and the one check the human should run before applying.

## After the human applies

When told the proposal was applied: run the four queries and the `kubectl` check, report each
as pass or fail with the value, and say plainly whether the workload is healthy. If any check
fails, go back to step 3. Do not claim success on a partial result.
