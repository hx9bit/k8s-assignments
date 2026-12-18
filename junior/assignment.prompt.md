Here is a practical **45-minute Kubernetes assignment** designed for a Junior DevOps interview. It tests real-world fundamentals—Deployments, ConfigMaps/Secrets, Services, health probes, and basic debugging—without requiring cloud billing or heavy tooling.

---

### Scenario: "Fix & Ship the Greeting Service"
A candidate is given a local cluster (`k3d`) and a starter folder containing **three intentionally broken YAML manifests** for a lightweight web service (`greeting-api`) that reads an environment variable (`GREETING_MSG`) and a secret (`API_TOKEN`), exposes port `8080`, and returns HTTP `200` on `/healthz`.

The candidate's goal is to get the service running reliably, reachable inside the cluster, and resilient to basic failures within **45 minutes**.

---

### Suggested 45-Minute Timebox

| Time | Phase | What the Candidate Does |
| :--- | :--- | :--- |
| **0–10 min** | **Inspect & Diagnose** | Applies or inspects the starter manifests, checks `kubectl get pods`, `kubectl describe`, and `kubectl logs` to spot configuration and selector mismatches. |
| **10–25 min** | **Deploy & Wire Config** | Fixes a `Deployment` (e.g., bad image tag or wrong container port), creates a `ConfigMap` for `GREETING_MSG`, and creates a `Secret` for `API_TOKEN`. |
| **25–35 min** | **Expose & Verify** | Fixes a `ClusterIP` `Service` (e.g., label selector mismatch or wrong `targetPort`), tests connectivity from a temporary curl/busybox pod, and adds readiness/liveness probes. |
| **35–45 min** | **Scale & Debrief** | Scales replicas to `3`, tests rolling update/rollback or pod deletion self-healing, and walks through what broke and why in a short 5-minute readout. |

---

### Starter Broken Manifests (What to Give Them)
Provide a single `broken-app.yaml` (or three separate files) with 4–5 clear junior-level bugs:
1. **Deployment image/tag typo:** e.g., `nginx:1.27-alpin` (triggers `ErrImagePull` / `ImagePullBackOff`) or a simple mock container exiting immediately (`CrashLoopBackOff`).
2. **Missing ConfigMap / Secret reference:** Deployment references a `ConfigMap` and `Secret` that don't exist yet (`CreateContainerConfigError`).
3. **Service selector mismatch:** `Service` `selector` doesn't match the `Deployment` pod labels (`app=greeting-api` vs `app=greeting`), resulting in empty endpoints.
4. **Missing readiness probe or resource requests:** Candidate adds sensible CPU/memory requests/limits and a readiness probe on `/healthz`.

---

### Candidate Deliverables (At Minute 40)
* Working YAML manifests in a clean folder or single file (`kubectl apply -f` succeeds cleanly).
* `3` healthy `Ready` pods in a `Deployment` (not standalone `Pod`s).
* A working `ClusterIP` `Service` verified via `kubectl run` / port-forward or an in-cluster test pod.
* Brief explanation of **one failure they hit** and **one thing they would improve** before production (such as external secret management, `NetworkPolicy`, or running as a non-root user).

---

### Quick Grading Rubric (10 Points)
* **Debugging & `kubectl` fluency (3 pts):** Uses `describe`, `logs`, and `get events` methodically rather than guessing.
* **Core K8s primitives (3 pts):** Correctly wires `Deployment`, `ConfigMap`, `Secret`, and `Service` selectors/ports.
* **Reliability & hygiene (2 pts):** Sets resource requests/limits and probes cleanly without overcomplicating.
* **Communication & trade-offs (2 pts):** Clearly explains root causes and identifies sensible next steps.
