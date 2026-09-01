## Done

A rollback is recorded as a **new, higher** revision — it does not rewind the counter. So revision 3
can be a rollback to revision 1's content. `helm history` shows exactly that in its description
column.

Commands worth having in muscle memory: `helm repo add/update`, `helm search repo`,
`helm install --set k=v`, `helm upgrade`, `helm history`, `helm rollback <rel> <rev>`,
`helm get values`, `helm uninstall`.
