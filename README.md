# Scoop (un)installer

[![ci-badge](https://github.com/ScoopInstaller/Install/actions/workflows/ci.yml/badge.svg)](https://github.com/ScoopInstaller/Install/actions/workflows/ci.yml)

## Installation

### Prerequisites

[PowerShell](https://aka.ms/powershell) latest version or [Windows PowerShell 5.1]

- The PowerShell [Language Mode] is required to be `FullLanguage` to run the installer and Scoop.
- The PowerShell [Execution Policy] is required to be one of `RemoteSigned`, `Unrestricted` or `ByPass` to run the installer. For example, it can be set to `RemoteSigned` via:

  ```powershell
  Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser
  ```

### Typical Installation

Run this command from a **non-admin** PowerShell to install scoop with default configuration,
scoop will be install to `C:\Users\<YOUR USERNAME>\scoop`.

```powershell
irm get.scoop.sh | iex
```

You can use proxies if you have network trouble in accessing GitHub.

```powershell
iex "& {$(irm get.scoop.sh -Proxy 'http://<ip:port>')} -Proxy 'http://<ip:port>'"

# or
$env:HTTP_PROXY='http://<ip:port>'
$env:HTTPS_PROXY='http://<ip:port>'
irm get.scoop.sh | iex
```

### Advanced Installation

If you want to have an advanced installation, you can download the installer and manually execute it with parameters.

```powershell
irm get.scoop.sh -outfile 'install.ps1'
```

To see all configurable parameters of the installer.

```powershell
.\install.ps1 -?
```

For example, you could install scoop to a custom directory, configure scoop to install
global programs to a custom directory, and bypass system proxy during installation.
The custom directories should be absolute paths.

```powershell
.\install.ps1 -ScoopDir 'D:\Applications\Scoop' -ScoopGlobalDir 'F:\GlobalScoopApps' -NoProxy
```

Or you can use the legacy method to configure custom directory by setting Environment Variables.

```powershell
$env:SCOOP='D:\Applications\Scoop'
$env:SCOOP_GLOBAL='F:\GlobalScoopApps'
[Environment]::SetEnvironmentVariable('SCOOP_GLOBAL', $env:SCOOP_GLOBAL, 'Machine')
irm get.scoop.sh | iex
```

#### Eager Checks

Before installation, the installer runs eager checks and aborts if any of them
fail. Eager checks ensure that the installation is performed according to
recommended practices. If you know what you are doing, you can pass the
`-Force` parameter to skip these eager checks.

When `-Force` is used, the installer prints a warning, and all other critical
checks are still enforced.

```powershell
irm get.scoop.sh -outfile 'install.ps1'
.\install.ps1 -Force
# or one-liner
iex "& {$(irm get.scoop.sh)} -Force"
```

##### For Admin

Installation under the administrator console has been disabled by default for
security considerations. If you know what you are doing and want to install
Scoop as administrator. Please execute the installer with the `-Force` or
`-RunAsAdmin` parameter in an elevated console. Here is the example:

```powershell
irm get.scoop.sh -outfile 'install.ps1'
.\install.ps1 -RunAsAdmin [-OtherParameters ...]
# or one-liner
iex "& {$(irm get.scoop.sh)} -RunAsAdmin"
```

#### CI Pipeline

It's common to use Scoop in CI pipelines to install tools. Here is an example
for GitHub Actions:

```yaml
- name: Install Scoop
  shell: pwsh
  run: irm get.scoop.sh | iex
```

If the CI environment does not have the `$env:CI` variable set, you might need
to explicitly `exit $LASTEXITCODE` to propagate the installation result to the
pipeline, or set `$env:CI` before the installation command.

```yaml
- name: Install Scoop
  shell: pwsh
  run: |
    irm get.scoop.sh | iex
    exit $LASTEXITCODE
```

### Silent Installation

You can redirect all outputs to Out-Null or a log file to silence the installer.
And you can use `$LASTEXITCODE` to check the installation result, it will be `0`
when the installation success.

```powershell
# Omit outputs
.\install.ps1 [-Parameters ...] | Out-Null
# Or collect logs
.\install.ps1 [-Parameters ...] > install.log
# Get result
$LASTEXITCODE
```

## License

The project is released under the [Unlicense License](LICENSE) and into the public domain.

[Windows PowerShell 5.1]: https://www.microsoft.com/en-us/download/details.aspx?id=54616
[Language Mode]: https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_language_modes
[Execution Policy]: https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_execution_policies
