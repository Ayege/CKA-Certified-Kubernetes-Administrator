## 05 — NetworkPolicy Basics

Start simple: one namespace, three pods, one policy.

**Grading note.** Enforcement depends on the CNI, and a non-enforcing CNI would let a wrong answer
pass a traffic test. So the checks read your **policy spec**, the way the exam grader does. Run the
`curl` tests anyway — if they behave as described, your CNI enforces and you get real feedback free.
