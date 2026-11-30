## Done

Takeaways:

- `completions` is how many successful runs you need, and `parallelism` is how many run at once.
  Both are Job-level fields.
- Job pods must use `restartPolicy: Never` or `OnFailure`.
- Cron field order: `minute hour day-of-month month day-of-week`. `0 * * * *` is hourly on the
  hour, and `*/5 * * * *` is every five minutes.
- `k create job NAME --from=cronjob/<cron>` runs a CronJob immediately without changing its schedule.
- `suspend: true` pauses a CronJob without deleting it. History limits decide how many finished
  Jobs it keeps.

Fastest exam commands:

```plain
k create job NAME --image=busybox -- echo hi
k create cronjob NAME --image=busybox --schedule="*/5 * * * *" -- echo hi
k create job test-run --from=cronjob/NAME
k wait --for=condition=complete job/NAME --timeout=120s
```{{copy}}

### Docs

- [Jobs](https://kubernetes.io/docs/concepts/workloads/controllers/job/)
- [CronJob](https://kubernetes.io/docs/concepts/workloads/controllers/cron-jobs/)
- [Running Automated Tasks with a CronJob](https://kubernetes.io/docs/tasks/job/automated-tasks-with-cron-jobs/)
