## Task

1. Namespace `exercise-20` labelled `enforce: restricted`
2. Namespace `exercise-20-baseline` labelled `enforce: baseline`
3. Namespace `exercise-20-audit` labelled `audit: restricted` **and** `warn: restricted`
   (no enforce)

<details><summary>Hint</summary>

`k label ns exercise-20 pod-security.kubernetes.io/enforce=restricted`

</details>

<details><summary>Solution</summary>

```plain
k create ns exercise-20
k create ns exercise-20-baseline
k create ns exercise-20-audit
k label ns exercise-20          pod-security.kubernetes.io/enforce=restricted
k label ns exercise-20-baseline pod-security.kubernetes.io/enforce=baseline
k label ns exercise-20-audit    pod-security.kubernetes.io/audit=restricted
k label ns exercise-20-audit    pod-security.kubernetes.io/warn=restricted
```{{exec}}

</details>
