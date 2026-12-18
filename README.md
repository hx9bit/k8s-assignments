# DevOps assignments

| Assignment | Time | Goal |
| --- | --- | --- |
| [Junior 1 · Fix & Ship the Greeting Service](#junior-1--fix--ship-the-greeting-service) | 45 minutes after setup | Diagnose a broken Kubernetes deployment and demonstrate that the service recovers from a pod failure. |
| [Junior 2 · Restore the Greeter](#junior-2--restore-the-greeter) | 45 minutes after setup | Restore external HTTP traffic through Traefik while restricting pod ingress. |

## Junior 1 · Fix & Ship the Greeting Service

Run a small HTTP service on a local Kubernetes cluster using k3d. The [starter YAML](junior1/broken-app.yaml) contains a ConfigMap, Deployment, and ClusterIP Service. The application is intentionally broken. The [assignment brief](junior1/assignment.prompt.md) includes the grading rubric and troubleshooting hints.

### Prerequisites

Use a Bash terminal with Git, a running [Docker](https://docs.docker.com/get-docker/) engine, [k3d](https://k3d.io/), and [kubectl](https://kubernetes.io/docs/tasks/tools/). You need internet access to pull images and free TCP ports **5111** and **8081**. No cloud account is required.

Run these checks before starting. Confirm that Docker reports both a client and a server.

```bash
git --version
docker version
k3d version
kubectl version --client
```

### Set up the environment

> **Reset warning** — [setup-k3d.sh](junior1/setup-k3d.sh) deletes and recreates any existing cluster named `devops-junior-eval`, registry named `junior-eval-registry`, and Docker network named `k3d-junior-eval-net`. It also switches your active kubectl context. Use a local machine where these resources are disposable.

From the repository root, run the following commands. Stay in `junior1/` for the rest of the exercise.

```bash
cd junior1
bash setup-k3d.sh
kubectl config current-context
kubectl get nodes
kubectl -n interview-app get deployment,pods,svc,configmap
```

Confirm the context is `k3d-devops-junior-eval` and both nodes are Ready. The script seeds a local registry and applies the starter YAML in `interview-app`. Application pods may fail immediately. If setup exits before printing **Setup complete**, resolve the setup error before starting the timer.

### Start recording before the first diagnostic command

The bundled [terminal recorder](terminal-record/README.md) requires Linux, Bash, Python 3.11+ and an interactive terminal. Agree on recording and sharing with the candidate first. Commands, output and echoed input can include sensitive data, even when commands start with a space. Use dummy credentials and avoid printing Secret contents.

Run these commands from your chosen assignment directory **after setup**. Keep this terminal open. The outer shell remembers the private directory for this attempt.

```bash
python3 --version
review_dir=$(mktemp -d "$HOME/junior-review.XXXXXXXX")
echo "$review_dir"
../terminal-record/terminal-record record -d "$review_dir"
```

Wait for **Recording to** and a new Bash prompt. Start the timer and work in that shell. The recorder captures commands, timestamps, exit codes and terminal output. External editor changes and spoken explanations may be invisible. After editing, run the relevant checks in this shell and keep your final YAML for review. If you exit early, rerun only the last command from the outer shell to create the next numbered session.

### Work through the assignment

**0–10 minutes · Diagnose the failure**

Make a working copy once so you can compare your changes with the starter.

```bash
cp broken-app.yaml solution.yaml
kubectl -n interview-app describe pods
kubectl -n interview-app get events --sort-by=.metadata.creationTimestamp
kubectl -n interview-app logs deployment/greeting-api
```

If the container has never started, logs may be unavailable. Read the pod events first. Repeat these checks after each fix because one failure can hide another.

**10–25 minutes · Configure the application**

Edit `solution.yaml`. Choose a pullable image, wire `GREETING_MSG` to the existing ConfigMap, and add a Secret for `API_TOKEN` as a separate YAML document using `---`. Use a dummy token. The echo server only returns the greeting, so the HTTP response cannot verify the token.

Apply changes as you go. Rerunning setup resets the cluster.

```bash
kubectl -n interview-app apply -f solution.yaml
kubectl -n interview-app get pods --show-labels
```

**25–35 minutes · Connect and test the Service**

Check that the process listens on port 8080, the Service selects the right pods, and traffic reaches the listener. Configure readiness and liveness probes for `/healthz`. Review the existing CPU and memory requests and limits. Reapply your YAML, then test from inside the cluster.

```bash
kubectl -n interview-app apply -f solution.yaml
kubectl -n interview-app rollout status deployment/greeting-api --timeout=90s
kubectl -n interview-app get endpointslices -l kubernetes.io/service-name=greeting-svc
kubectl -n interview-app run greeting-check --image=busybox:1.36 --restart=Never --rm -i -- \
  sh -ec 'wget -qO- http://greeting-svc:8080/ && wget -SO- http://greeting-svc:8080/healthz'
```

Look for ready backend addresses, the greeting from the ConfigMap, and HTTP 200 for `/healthz`. Host port 8081 points to Traefik. The starter has no Ingress route to the Service.

**35–40 minutes · Demonstrate recovery**

Set the Deployment replica count to three in `solution.yaml`. Wait for the rollout, delete one application pod, and watch the Deployment replace it.

```bash
kubectl -n interview-app apply -f solution.yaml
kubectl -n interview-app rollout status deployment/greeting-api --timeout=90s
pod=$(kubectl -n interview-app get pods -l app=greeting-api -o jsonpath='{.items[0].metadata.name}')
kubectl -n interview-app delete pod "$pod"
kubectl -n interview-app get pods -w
```

Press Ctrl+C once three pods show `1/1` Ready. Repeat the in-cluster HTTP test to verify recovery.

**40–45 minutes · Hand in and explain**

Submit the complete `solution.yaml` and show the three healthy replicas and successful HTTP test. Explain one failure, the evidence that identified its cause, how you verified the fix, and one improvement you would make before production.

### Stop recording and generate the evaluation prompt

After the final checks, type `exit` or press Ctrl+D once to return to the original shell. From the same assignment directory, combine its evaluation instructions ([Junior 1](junior1/evaluation.prompt.md) or [Junior 2](junior2/evaluation.prompt.md)) with this attempt's recordings in numerical order.

```bash
(
  set -eu
  umask 077
  mapfile -t sessions < <(printf '%s\n' "$review_dir"/session.*.jsonl | sort -V)
  ../terminal-record/terminal-record prompt --assignment-file evaluation.prompt.md \
    "${sessions[@]}" > "$review_dir/review.md"
)
```

The command creates a local prompt, including the full logs. It uploads nothing. If generation fails, fix the reported error and regenerate before using the file. Review and redact `review.md` before sharing it with an approved evaluator. Include a sanitized copy of `solution.yaml` and brief debrief notes so the reviewer can assess work outside the terminal.

The prompt asks for a timeline of decisions, checks against each deliverable, a score using the assignment rubric (10 points for Junior 1 or 100 for Junior 2), and specific feedback. Missing evidence should lead to follow-up questions. Keep recordings private and remove them when the review is complete according to your retention policy.

### Clean up

After the review, remove the exercise resources. Skip any resource already removed by k3d.

```bash
k3d cluster delete devops-junior-eval
k3d registry list
k3d registry delete junior-eval-registry
docker network rm k3d-junior-eval-net
```

Check `kubectl config current-context` before working on another cluster.

## Junior 2 · Restore the Greeter

This independent junior-to-mid exercise covers pod startup, Service routing,
Ingress and NetworkPolicy. Read the [brief and scoring rubric](junior2/assignment.prompt.md)
and inspect the [starter manifest](junior2/broken-app.yaml).

Use the [same prerequisites](#prerequisites) plus curl. Junior 2 uses free
TCP ports **5050** and **8080** in place of the Junior 1 ports.

> **Reset warning** — [Setup](junior2/setup-k3d.sh) replaces the local
> `greeter-lab` cluster and `greeter-reg` registry and switches kubectl
> context. Use disposable resources only.

From the repository root, run

```bash
cd junior2
bash setup-k3d.sh
kubectl config current-context
kubectl get nodes
```

Wait for **Setup complete**, context `k3d-greeter-lab` and a Ready node.
Setup seeds the registry, waits for CoreDNS and Traefik and applies the
broken workload in `greeter-prod`. Resolve setup errors before starting.

Follow the [recording steps](#start-recording-before-the-first-diagnostic-command)
from `junior2/`. Start the timer and run

```bash
cp broken-app.yaml solution.yaml
kubectl -n greeter-prod get deployment,pods,svc,endpointslices,ingress,networkpolicy
```

Work through the [Junior 2 acceptance checks](junior2/assignment.prompt.md#acceptance-checks).
Submit `solution.yaml` and your incident note. Follow the
[evaluation steps](#stop-recording-and-generate-the-evaluation-prompt)
from `junior2/` to use its 100-point rubric.

After review, delete the lab and check your context. Skip the registry
deletion if k3d already removed it.

```bash
k3d cluster delete greeter-lab
k3d registry list
k3d registry delete greeter-reg
kubectl config current-context
```
