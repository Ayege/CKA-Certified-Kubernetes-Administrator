## Done

Three rules that decide most NetworkPolicy questions:

- **Ingress is evaluated at the destination, egress at the source.** If either side denies, the
  packet dies. A perfect ingress rule is useless when the sender has default-deny egress.
- **Selecting a pod in an egress policy denies its DNS.** Always add the port 53 rule.
- **`podSelector` inside `from`/`to` is namespace-local.** Cross-namespace needs `namespaceSelector`.

And the diagnostic worth memorising: a **timeout** means policy dropped it; **connection refused**
means policy let it through and nothing was listening. Do not debug the wrong problem.
