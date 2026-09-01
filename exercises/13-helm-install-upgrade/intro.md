## 13 — Helm Install & Upgrade

Helm is on the CKA syllabus at a shallow depth: install, upgrade, history, rollback, and reading
values. You will not be asked to write a chart.

`helm` and a local chart repository are being installed in the background — give the intro ~60
seconds before starting. If `helm repo list` is empty when you begin, wait a little longer.

The one thing worth internalising: **Helm revisions are not Deployment revisions.** `helm rollback`
and `kubectl rollout undo` count separately and can disagree.
