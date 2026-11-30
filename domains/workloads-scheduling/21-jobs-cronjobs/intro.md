## 21 — Jobs & CronJobs

A **Job** runs pods until a given number of them finish successfully, then stops. A **CronJob**
creates a new Job on a schedule. Both appear on the exam as "run this task N times" or "run this
every hour", and graders check the exact fields.

The fields that carry the marks:

- `completions`: how many successful pods before the Job is done
- `parallelism`: how many pods run at once (1 = one after another)
- `backoffLimit`: how many retries before the Job is marked Failed (default 6)
- `successfulJobsHistoryLimit` / `failedJobsHistoryLimit`: how many finished Jobs a CronJob keeps

One that catches people: a Job's pod template must use `restartPolicy: Never` or `OnFailure`.
`Always` is rejected, because a pod that always restarts can never complete.

### What you will do

1. Create a Job that runs three times, one pod at a time, and read its output.
2. Create an hourly CronJob and trigger it manually without waiting for the schedule.

The terminal waits until setup finishes. Nothing is pre-created. Both objects go in the `default`
namespace.
