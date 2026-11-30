## Mock Exam 04 — full length

Seventeen tasks. **120 minutes. 100 points. Pass mark 66% (66 points).**

This is the closest thing here to the real sitting: the same number of questions, the same clock,
and the mix of domains the 2025 curriculum examines (Helm, Gateway API, CRDs, sidecars, cri-dockerd,
PriorityClass, `kubectl patch` alongside the classics). That works out to about 7 minutes a question.

The questions are adapted from the community
[CKA-PREP-2025-v2](https://github.com/markdjones82/CKA-PREP-2025-v2/tree/custom-main) set, which
links a video walkthrough for each one. They are reworded and re-seeded so all of them can share
one cluster.

### How this exam is graded (like the real CKA)

- **Partial credit.** Each question is split into requirements, and each requirement is worth part
  of the question's points.
- **Hidden until you submit.** **Check** records your answer without telling you the score. You can
  skip a question and come back. The last step, **Submit**, grades everything at once.
- **Final state counts.** Grading reads the live cluster at submit time. Break something after you
  checked it and you lose those points.
- **Exact names and namespaces.** An object in the wrong namespace earns nothing. Each question says
  which namespace it uses. Many use `default`.

### Rules, matching the real thing

- kubernetes.io/docs (and its blog) are allowed. Helm and Gateway API docs are allowed in the real
  exam too.
- If a task will take more than 10 minutes, skip it and come back.
- Q2 downloads a Helm chart, so it needs internet access.
- Q8 happens on `node01` (`ssh node01`). Everything else runs from `controlplane`.
- Run `remaining` in the terminal for your clock.

**Q17 breaks the cluster.** Do it last, deliberately. If the API server is still down when you
submit, Q1–Q16 fall back to the scores recorded at your last Check. The real exam gives each
question its own cluster; this one is shared.

Setup takes a few minutes (Docker, Helm, metrics-server, CRDs and about a dozen images). The terminal
waits until it is ready. Your clock starts then.
