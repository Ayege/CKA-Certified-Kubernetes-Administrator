### Q3 — 5 points · Workloads & Scheduling

The Deployment `wordpress` in namespace `default` writes its log to `/var/log/wordpress.log` inside
its container.

Update it to add a sidecar container:

- name `sidecar`, image `busybox:stable`
- it runs `/bin/sh -c "tail -f /var/log/wordpress.log"` (`tail -F` is fine too)
- both containers must see the same `/var/log`, using a shared volume mounted at `/var/log`

Keep the existing `wordpress` container as it is, apart from the volume mount.

---

Press **Check** to record your answer, or skip ahead and come back. Nothing is revealed until you submit. Run `remaining` for your clock.
