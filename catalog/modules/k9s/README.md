# K9s

Installs the `k9s` terminal interface for Kubernetes clusters.

## Select

Add `lmx:k9s` to `[nixos] modules` in `limanix.toml` and
[apply the change](https://docs.limanix.dev/vms/update#apply-a-change).

```toml
[nixos]
modules = ["lmx:k9s"]
```

If you already install `k9s` through `[nixos] packages`, remove that entry when
you select the module. Both entries install the `k9s` command.

## Use

K9s reads Kubernetes credentials and contexts through the normal kubeconfig
lookup. Run it inside the VM with the context you want to use.

```console
k9s --context my-context
```

## Colors

The default `system` theme uses K9s with its usual skin behavior.
A named theme in `[theme]` of `limanix.toml` provides a fallback
skin from the guest's palette. K9s first checks `K9S_SKIN`, the active context's
skin, and the global `k9s.ui.skin` setting in its usual order. The fallback is
used when none of those selects an existing skin file.

Keep personal skins in the K9s `skins` directory and select them through
[K9s's own skin settings](https://k9scli.io/topics/skins/). The module's
fallback skin lives in the Nix store. Kubeconfig and personal K9s configuration
files remain under your control.
