# Windows hosts file (workstation)

Add these entries to `C:\Windows\System32\drivers\etc\hosts` (run Notepad as Administrator).
Replace `CAF_IP` and `CAF_HOSTNAME` with values from your `caf.env`.

```
CAF_IP  CAF_HOSTNAME
CAF_IP  gitlab.CAF_HOSTNAME
CAF_IP  minio.CAF_HOSTNAME
CAF_IP  vscode.CAF_HOSTNAME
CAF_IP  radkit.CAF_HOSTNAME
CAF_IP  netascode.CAF_HOSTNAME
CAF_IP  platdocs.CAF_HOSTNAME
```

Example (RFC 5737 documentation IPv4 `192.0.2.54`):

```
192.0.2.54  caf.example.lab
192.0.2.54  gitlab.caf.example.lab
192.0.2.54  minio.caf.example.lab
192.0.2.54  vscode.caf.example.lab
192.0.2.54  radkit.caf.example.lab
192.0.2.54  netascode.caf.example.lab
192.0.2.54  platdocs.caf.example.lab
```
