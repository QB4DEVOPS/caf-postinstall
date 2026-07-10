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

Example:

```
192.168.1.54  caf-st-01.test.lab
192.168.1.54  gitlab.caf-st-01.test.lab
192.168.1.54  minio.caf-st-01.test.lab
192.168.1.54  vscode.caf-st-01.test.lab
192.168.1.54  radkit.caf-st-01.test.lab
192.168.1.54  netascode.caf-st-01.test.lab
192.168.1.54  platdocs.caf-st-01.test.lab
```
