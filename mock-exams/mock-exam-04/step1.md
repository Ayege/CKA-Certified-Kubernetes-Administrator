### Q1 — 6 points · Storage

Someone deleted the MariaDB Deployment in namespace `mariadb`, and its PersistentVolumeClaim went
with it. The data survived: the PersistentVolume `mariadb-pv` has reclaim policy `Retain` and is the
only PV in the cluster. Bring the database back on that same volume.

1. Create a PersistentVolumeClaim `mariadb` in namespace `mariadb`:
   - access mode `ReadWriteOnce`
   - storage `250Mi`
   - it must bind to the existing PV `mariadb-pv`, not to a new volume
2. Edit the Deployment manifest at `~/mariadb-deploy.yaml` so it uses the PVC you created
3. Apply it, and make sure the Deployment is running and stable

---

Press **Check** to record your answer, or skip ahead and come back. Nothing is revealed until you submit. Run `remaining` for your clock.
