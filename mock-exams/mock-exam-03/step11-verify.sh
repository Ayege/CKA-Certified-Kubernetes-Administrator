#!/bin/bash
# CKA-style: record this answer silently (partial credit, graded on final state at submit).
# Always exits 0 so you can skip ahead, as in the real exam. Rubric: grader.sh in this folder.
if [ ! -f /opt/.exam/grade.sh ]; then
  echo "The exam grader is not installed yet: setup did not finish. Restart the scenario."
  exit 1
fi
bash /opt/.exam/grade.sh record 11
exit 0
