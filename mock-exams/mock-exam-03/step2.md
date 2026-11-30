### Q2 — 6 points · CronJob with schedule and history limits

In namespace `q2`, create a CronJob `backup-job` that:

- runs every 30 minutes (`*/30 * * * *`)
- uses image `busybox:latest`, running `echo "Backup completed"`
- keeps `3` successful and `2` failed Jobs in its history
- stops any Job that runs longer than `300` seconds (`activeDeadlineSeconds`)
- uses `restartPolicy: Never`

`kubectl explain cronjob.spec` and `kubectl explain cronjob.spec.jobTemplate.spec` show where each
field lives.

---

Press **Check** to record your answer, or skip ahead and come back. Nothing is revealed until you submit. Run `remaining` for your clock.
