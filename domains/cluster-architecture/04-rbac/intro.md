## 04 — RBAC

Three things sink people here:

1. **Core API group is `""`**, not `"v1"` — pods, services, configmaps, secrets.
2. **`--as` format is unforgiving**: `system:serviceaccount:<ns>:<name>`. Anything else silently
   answers `no`.
3. **Wildcards do not cover subresources.** `resources: ["*"]` does not grant `deployments/scale`.

Step 3 is entirely about #3, because that is the one that costs points.
