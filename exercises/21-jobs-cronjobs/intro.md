## 21 — Jobs & CronJobs

The fields that carry the marks:

- `completions` — how many successful pods before the Job is done
- `parallelism` — how many run at once (1 = serial)
- `backoffLimit` — retries before the Job is marked Failed
- `successfulJobsHistoryLimit` / `failedJobsHistoryLimit` — how many finished Jobs a CronJob keeps

And one that catches people: a Job's pods have `restartPolicy: Never` or `OnFailure`. `Always` is
rejected, because a Job that always restarts can never complete.
