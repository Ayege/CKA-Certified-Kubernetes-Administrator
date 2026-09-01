## Done

Memorise this one command:

```plain
k auth can-i --list --as=system:serviceaccount:<ns>:<sa> -n <ns>
```{{copy}}

When the answer is unexpectedly `no`, check in order: does the SA exist → is the apiGroup right →
is it a subresource.
