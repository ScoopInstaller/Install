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

#### Custom Sources

By default, the installer clones Scoop and the main bucket from GitHub, and
downloads zip archives from GitHub when cloning fails. You can install from
other sources instead, for example from a company mirror or without internet
access. Each source can be a git repository, a zip archive, or both. A zip
archive can be a URL, a local path or a UNC path. A source you do not specify
keeps its GitHub default.

```powershell
# Install from zip archives on a network share
.\install.ps1 -ScoopAppRepoZip '\\server\share\scoop.zip' -ScoopMainBucketRepoZip '\\server\share\main.zip'

# Clone from a mirror, and install no main bucket
.\install.ps1 -ScoopAppRepoGit 'https://git.example.com/mirror/scoop.git' -NoMainBucket
```

You can also set the sources with the environment variables `SCOOP_APP_REPO_GIT`,
`SCOOP_APP_REPO_ZIP`, `SCOOP_MAIN_BUCKET_REPO_GIT` and `SCOOP_MAIN_BUCKET_REPO_ZIP`.
A parameter takes precedence over its environment variable.

When you clone Scoop from a custom git repository, the installer saves it as the
`scoop_repo` config and its default branch as `scoop_branch`, so `scoop update`
keeps using them. If the installer falls back to the zip archive, it cannot read
the branch. If the branch is not `master`, set it before the first update:
`scoop config scoop_branch <branch>`.

When the main bucket comes from a zip archive, the first `scoop update` replaces
it with a clone from GitHub. `scoop install` can also start this update. Scoop has
no config for another main bucket repository. To use a mirror, replace the bucket
yourself as soon as git is available, before you run one of these commands:

```powershell
scoop bucket rm main
scoop bucket add main 'https://git.example.com/mirror/main.git'
```

#### For Admin

Installation under the administrator console has been disabled by default for
security considerations. If you know what you are doing and want to install
Scoop as administrator. Please download the installer and manually execute it
with the `-RunAsAdmin` parameter in an elevated console. Here is the example:

```powershell
irm get.scoop.sh -outfile 'install.ps1'
.\install.ps1 -RunAsAdmin [-OtherParameters ...]
```

What if I don't care and just want a one-line command:

```powershell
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
