### Q13 — 5 points · Storage

1. Create a StorageClass `local-storage` with provisioner `rancher.io/local-path` and
   `volumeBindingMode: WaitForFirstConsumer`. Do not make it the default when you create it
2. Then patch it to make it the default StorageClass
3. Make sure `local-storage` is the **only** default StorageClass

Do not delete any existing StorageClass, and do not modify existing Deployments or
PersistentVolumeClaims.

---

Press **Check** to record your answer, or skip ahead and come back. Nothing is revealed until you submit. Run `remaining` for your clock.
