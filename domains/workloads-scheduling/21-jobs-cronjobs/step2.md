## Task

A backup script must run every hour on the hour. Create the CronJob, then prove it works now rather
than waiting up to an hour for the schedule.

Everything goes in the **`default`** namespace:

1. CronJob `hourly-backup`: schedule `0 * * * *`, image `busybox:1.37`, command
   `/bin/sh -c "echo backup-script.sh"`, `successfulJobsHistoryLimit: 3`
2. List CronJobs and note the next scheduled run
3. **Manually trigger it**: create a Job from the CronJob (any name, e.g. `manual-backup`)
4. Confirm the manual Job completed and its log shows `backup-script.sh`

<details><summary>What the checker verifies</summary>

- CronJob `hourly-backup` exists with schedule exactly `0 * * * *`
- `successfulJobsHistoryLimit` is `3`
- Its job template uses a `busybox` image
- A Job other than `cleanup-job` that uses a busybox image exists (your manual run)
- That Job has 1 successful completion (it waits up to about 80s)
- That Job's logs contain `backup-script.sh`

</details>

<details><summary>Hint</summary>

- `k create cronjob NAME --image=... --schedule="..." -- <command>` builds the CronJob. It has no
  history-limit flag, so patch or edit that field afterwards.
- `k create job NAME --from=cronjob/hourly-backup` runs the CronJob's job template right now.
- Docs: [CronJob](https://kubernetes.io/docs/concepts/workloads/controllers/cron-jobs/), see
  [Jobs history limits](https://kubernetes.io/docs/concepts/workloads/controllers/cron-jobs/#jobs-history-limits),
  and [Running Automated Tasks with a CronJob](https://kubernetes.io/docs/tasks/job/automated-tasks-with-cron-jobs/).

</details>

<details><summary>Solution</summary>

```plain
k create cronjob hourly-backup --image=busybox:1.37 --schedule="0 * * * *" -- /bin/sh -c "echo backup-script.sh"
k patch cronjob hourly-backup -p '{"spec":{"successfulJobsHistoryLimit":3}}'
k get cronjob hourly-backup
k create job manual-backup --from=cronjob/hourly-backup
k wait --for=condition=complete job/manual-backup --timeout=120s
k logs job/manual-backup
```{{exec}}

**Why this works**

- Cron fields are `minute hour day-of-month month day-of-week`, so `0 * * * *` means minute 0 of
  every hour.
- Quote the schedule so the shell doesn't expand the `*` characters into filenames.
- Everything after `--` becomes the container command, so `/bin/sh -c "echo backup-script.sh"`
  runs through a shell.
- `successfulJobsHistoryLimit` is a top-level CronJob field (`spec.successfulJobsHistoryLimit`), so
  a simple merge patch sets it.
- `--from=cronjob/hourly-backup` copies the CronJob's `jobTemplate` into a new Job and runs it at
  once, without touching the schedule. That is how you test a CronJob.
- `k get cronjob` shows `LAST SCHEDULE`. Use `k describe cronjob hourly-backup` to see more detail.

**Common mistakes**

- Leaving out the quotes around the schedule: the shell turns `*` into filenames and you get
  `invalid schedule`.
- Changing the schedule to `* * * * *` to test it: that changes the graded value. Use `--from` instead.
- Writing the command without `--`: kubectl treats `/bin/sh` as a stray argument and errors out.
- Putting `successfulJobsHistoryLimit` inside `jobTemplate`: it is a CronJob field, not a Job field.

**Check it yourself**

```plain
k get cronjob hourly-backup -o custom-columns=SCHEDULE:.spec.schedule,HISTORY:.spec.successfulJobsHistoryLimit
k get jobs
k logs job/manual-backup
```{{exec}}

</details>
