# Restore the Greeter through Traefik

You have 45 minutes after setup. Clients cannot reach the two-replica
`greeter` API in `greeter-prod`. Restore the public route while keeping
ingress restricted. Work in a copy of `broken-app.yaml` called `solution.yaml`.
Setup already applied the starter. Rerunning setup resets the lab.

## Operating requirements

- Use the seeded `greeter-reg:5050/greeter` repository. Discover available
  tags with `curl -fsS http://127.0.0.1:5050/v2/greeter/tags/list`.
- Keep the ConfigMap and inject GREETING_TOKEN from the existing dummy Secret.
  The echo server ignores the token. Verify the reference without printing values.
- Keep two Ready replicas, an HTTP readiness probe on /readyz, and the
  configured listener. The echo server answers any path, so this probe
  demonstrates HTTP reachability only.
- Preserve the Ingress host and Service port 80. Allow only Traefik pods
  in kube-system to reach the application listener over TCP. Keep other
  pod ingress denied. Do not change cluster components or use port forwarding.

## Suggested timing

Spend 5 minutes capturing initial symptoms, 15 getting pods Ready, 15
tracing traffic from Traefik through the Service to the pods, and 10
verifying and documenting the result. Recheck events after each change.

## Acceptance checks

Run from the assignment directory. Apply edits as often as needed.

```bash
kubectl apply -f solution.yaml
kubectl -n greeter-prod rollout status deployment/greeter --timeout=90s
kubectl -n greeter-prod get pods -o wide
kubectl -n greeter-prod get endpointslices -l kubernetes.io/service-name=greeter-svc -o yaml
curl -fsS -H 'Host: greeter.localtest.me' http://127.0.0.1:8080/healthz
for i in {1..10}; do
  curl -fsS -H 'Host: greeter.localtest.me' http://127.0.0.1:8080/
done
```

Expect two ready backend addresses, HTTP success on both paths and
`Hello from k3d <pod-name>` from both replicas over repeated requests.
Historical warnings are expected. Investigate ongoing failures.

Submit the complete manifest and a short incident note covering impact,
evidence, root causes, fixes and verification. Include any unresolved issues.

## Scoring out of 100

| Evidence | Points |
| --- | ---: |
| Initial triage using pod events, endpoints and routing configuration | 15 |
| Seeded image and Secret injection | 20 |
| Working readiness, Service selection and target port | 20 |
| Working Ingress with traffic restricted by namespace, pod and port | 25 |
| Reproducible manifest, rollout, both responses and incident note | 20 |
