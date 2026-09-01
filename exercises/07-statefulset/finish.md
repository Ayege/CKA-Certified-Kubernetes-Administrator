## Done

Scaling a StatefulSet **down** does not delete the PVCs it created. Neither does deleting the
StatefulSet. If a question asks you to reclaim the storage, you delete the PVCs by hand.

Stable DNS is the other half: `<pod>.<service>.<ns>.svc.cluster.local`, which only works because
the governing Service is headless.
