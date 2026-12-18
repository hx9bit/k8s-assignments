# Fix & Ship the Greeting Service

You have 45 minutes after setup. The cluster already contains a ConfigMap,
Deployment and ClusterIP Service in `interview-app`. Work in a copy of
`broken-app.yaml` called `solution.yaml`. Restore the greeting on port 8080
and demonstrate recovery from a pod failure.

### Suggested 45-Minute Timebox

| Time | Phase | What the Candidate Does |
| :--- | :--- | :--- |
| **0–10 min** | **Inspect & Diagnose** | Applies or inspects the starter manifests, checks `kubectl get pods`, `kubectl describe`, and `kubectl logs` to spot configuration and selector mismatches. |
| **10–25 min** | **Deploy & Wire Config** | Fixes a `Deployment` (e.g., bad image tag or wrong container port), uses the existing `ConfigMap` for `GREETING_MSG`, and creates a `Secret` for `API_TOKEN`. |
| **25–35 min** | **Expose & Verify** | Fixes a `ClusterIP` `Service` (e.g., label selector mismatch or wrong `targetPort`), tests connectivity from a temporary curl/busybox pod, and configures readiness and liveness probes for `/healthz`. |
| **35–45 min** | **Scale & Debrief** | Scales replicas to `3`, tests rolling update/rollback or pod deletion self-healing, and walks through what broke and why in a short 5-minute readout. |

---

### Configuration requirements

Use a pullable HTTP echo image. Pass the ConfigMap greeting to the server
and inject `API_TOKEN` from a Secret with a dummy value. The server ignores
the token, so verify the reference separately. Review the existing CPU and
memory requests and limits. Include all resources in the submitted YAML.

### Candidate Deliverables
* Working YAML manifests in a clean folder or single file (`kubectl apply -f` succeeds cleanly).
* `3` healthy `Ready` pods in a `Deployment` (not standalone `Pod`s).
* A working `ClusterIP` `Service` verified from an in-cluster test pod. Show the configured greeting at `/` and HTTP 200 at `/healthz` after recovery.
* Brief explanation of **one failure they hit** and **one thing they would improve** before production (such as external secret management, `NetworkPolicy`, or running as a non-root user).

---

### Quick Grading Rubric (10 Points)
* **Debugging & `kubectl` fluency (3 pts):** Uses `describe`, `logs`, and `get events` methodically rather than guessing.
* **Core K8s primitives (3 pts):** Correctly wires `Deployment`, `ConfigMap`, `Secret`, and `Service` selectors/ports.
* **Reliability & hygiene (2 pts):** Sets resource requests/limits and probes cleanly without overcomplicating.
* **Communication & trade-offs (2 pts):** Clearly explains root causes and identifies sensible next steps.
