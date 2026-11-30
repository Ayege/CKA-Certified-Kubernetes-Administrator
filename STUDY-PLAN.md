# Four Weeks to the CKA

Assumes ~10 hours a week and that you can already navigate a cluster. Adjust the ratios, not the
structure.

The most useful thing in this plan is the **Friday timed drill**. Almost everyone who fails the CKA
fails on time, not on knowledge, and you cannot practise time by reading.

Numbers below refer to scenario directories under `exercises/`.

## Week 1 — Cover the ground

| Day | Work | Hours |
|---|---|---|
| Mon | 01, 02, 03. Then drill `k run ... $do > f.yaml` until it is automatic. | 2 |
| Tue | 04 (all three steps). RBAC is 25% of the exam and it starts here. | 2 |
| Wed | 06, 21, 24. Rollouts, jobs, patching. | 2 |
| Thu | 12, 25. Storage end to end. | 2 |
| Fri | Redo 04 **from scratch, timed, 15 minutes**, solutions closed. | 1 |
| Weekend | 07, 08, 10. Read the docs pages for RBAC and Persistent Volumes end to end. | 3 |

By Sunday you should write a Role and RoleBinding without looking anything up.

## Week 2 — Networking, config, and docs speed

Networking is where people lose points they thought they had.

| Day | Work | Hours |
|---|---|---|
| Mon | 05, then 28 steps 1–2. | 2 |
| Tue | 28 step 3 (egress + DNS), then rebuild all four policies from memory. | 2 |
| Wed | 19, 15. Ingress and Gateway API side by side — notice what maps to what. | 2 |
| Thu | 14, 13. Kustomize and Helm. Both are shallow; do not over-invest. | 2 |
| Fri | Timed drill: 28 cold, 20 minutes. | 1 |
| Weekend | 16, 20, 22, 23. Autoscaling, Pod Security, priority, resource sizing. | 3 |

**Docs speed is a real skill.** The exam allows kubernetes.io. People who pass have three or four
pages muscle-memorised. Time yourself finding the NetworkPolicy, Ingress and PV example YAML —
target under 30 seconds each.

## Week 3 — Troubleshooting and the first mock

The heaviest-weighted, least-practised domain.

| Day | Work | Hours |
|---|---|---|
| Mon | 11. Do not open the hints for the first 15 minutes. | 2 |
| Tue | 29. Same rule. This is the one that separates passes from fails. | 2 |
| Wed | 17, 18. `kubectl debug`, `crictl`, kubelet config. Drill until it is boring. | 2 |
| Thu | Redo 11 and 29. Both should now take under 10 minutes. | 1.5 |
| Fri | **Mock Exam 01, timed, scored.** Record your score and your slowest question. | 1 |
| Weekend | Rework whichever domain cost you most. Untimed, thoroughly. | 3 |

Scoring under 27 on Friday is useful information three weeks out, not a problem.

## Week 4 — Gaps, speed, and the advanced set

| Day | Work | Hours |
|---|---|---|
| Mon | 09 (kubeadm upgrade), start to finish, twice. Highest value per hour left. | 2.5 |
| Tue | 26, 27, 31 — the advanced trio. Expect retries; that is the point. | 2.5 |
| Wed | 30 plus every scenario you have not scored full marks on, timed. | 2 |
| Thu | **Mock Exam 02.** You should clear 30+. | 1 |
| Thu/Fri | **Mock Exam 04**, the full two-hour, 17-question sitting. Treat it as the dress rehearsal. | 2 |
| Fri | Light. Re-read your own notes from each `finish.md`. Confirm booking, ID, room. | 0.5 |
| Sat | **Exam day.** | |

If you only have three weeks, cut Week 2's Helm/Kustomize day and Week 4's advanced trio. They are
the lowest points-per-hour on this list.

## Exam-day mechanics

- Set context and namespace **first, every question**: `kubectl config use-context <x>`, then
  `kn <namespace>`. Most zero-scores are correct answers in the wrong place.
- Flag and skip anything past 8 minutes. No bonus points for finishing one hard question and running
  out of time on three easy ones.
- Alias setup takes 40 seconds and pays for itself by question three.
- Before editing anything in `/etc/kubernetes/manifests`, copy it to `/tmp`. If your edit is wrong,
  you have a way back.
- 66% to pass. You can get a third of it wrong. Play for the marks you can bank.

## Tracking

One line per session: date, scenario, minutes, score, and the one thing you had to look up. That
last column becomes your Week 4 revision list, and it is more useful than any score.
