## Mock Exam 01

Five tasks. **35 minutes. 40 points. Pass mark 66% (27 points).**

### How this exam is graded (like the real CKA)

- **Partial credit.** Each question is split into requirements, and each requirement is worth part
  of the question's points. Getting 6 of 8 is normal; leaving a question blank is not.
- **Hidden until you submit.** **Check** records your answer without telling you the score. You can
  skip a question and come back. The last step, **Submit**, grades everything at once.
- **Final state counts.** Grading reads the live cluster at submit time. Delete something after
  you've checked it and you lose those points.
- **Exact names and namespaces.** An object in the wrong namespace earns nothing.

### Rules, matching the real thing

- kubernetes.io/docs (and its blog) are allowed. Nothing else.
- If a task will take more than 8 minutes, skip it and come back. The biggest single cause of
  failure is spending 20 minutes on one 7-point question.
- Run `remaining` in the terminal for your clock.

**Q5 breaks the cluster.** Do it last, deliberately. If the API server is still down when you
submit, Q1–Q4 fall back to the scores recorded at your last Check (the real exam gives each question
its own cluster; this one is shared).

The terminal waits until the exam environment is ready. Your clock starts then.
