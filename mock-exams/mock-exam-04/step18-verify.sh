#!/bin/bash
# End of exam: grade every question against the final cluster state and write the report.
if [ ! -f /opt/.exam/grade.sh ]; then
  echo "The exam grader is not installed: setup did not finish. Restart the scenario."
  exit 1
fi
bash /opt/.exam/grade.sh report >/dev/null 2>&1
echo "Exam submitted. Run 'cat /opt/.exam/report.txt' to see your score report."
exit 0
