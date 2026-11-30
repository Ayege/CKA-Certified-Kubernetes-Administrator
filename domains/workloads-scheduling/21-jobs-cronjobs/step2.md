## Task

1. CronJob `hourly-backup` — schedule `0 * * * *`, image `busybox:1.37`, command
   `/bin/sh -c "echo backup-script.sh"`, `successfulJobsHistoryLimit: 3`
2. List CronJobs and note the next scheduled time
3. **Manually trigger it** — create a Job from the CronJob without waiting an hour
4. Confirm the manual Job completed and logged its output

<details><summary>Hint</summary>

```plain
k create job --from=cronjob/hourly-backup manual-backup
```{{copy}}

That `--from` flag is the whole point of this step. It is also how you test a CronJob on the exam
without editing the schedule.

</details>

<details><summary>Solution</summary>

```plain
k create cronjob hourly-backup --image=busybox:1.37 --schedule="0 * * * *" -- /bin/sh -c "echo backup-script.sh"
k patch cronjob hourly-backup -p '{"spec":{"successfulJobsHistoryLimit":3}}'
k get cronjob
k create job --from=cronjob/hourly-backup manual-backup
k get job manual-backup -w
k logs job/manual-backup
```{{exec}}

</details>
