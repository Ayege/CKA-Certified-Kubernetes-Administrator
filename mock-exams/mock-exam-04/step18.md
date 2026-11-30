### Submit the exam

This ends the exam. All 17 questions are re-graded **now**, against the cluster as it is, exactly like
the real CKA: only the final state counts, and each requirement earns its share of the question's
points (partial credit).

Before you submit:

- go back to any question you skipped (use **Back**), and check every object is in the namespace
  the question named
- make sure the cluster is healthy, because a broken API server means nothing can be graded
  (questions you pressed **Check** on keep their recorded score as a safety net)

Then press **Check**, or run:

```plain
exam-submit
```{{exec}}

The full report is saved to `/opt/.exam/report.txt`:

```plain
cat /opt/.exam/report.txt
```{{exec}}

Each line shows `+N` (earned) or `0/N` (missed) for one requirement. The next page has worked
solutions for every question.
