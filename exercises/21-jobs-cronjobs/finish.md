## Done

`k create job --from=cronjob/<name>` is the single most useful command here — it runs the CronJob
immediately without touching the schedule, which is exactly what "test that this CronJob works"
means under exam conditions.

Cron field order, since it is easy to blank on: `minute hour day-of-month month day-of-week`.
So `0 * * * *` is hourly on the hour; `*/5 * * * *` is every five minutes.

Also worth knowing: `suspend: true` pauses a CronJob without deleting it, and finished Jobs stick
around until the history limits evict them.
