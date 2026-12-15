BeforeAll {
    $script:OriginalScoop = $env:SCOOP
    $script:OriginalScoopGlobal = $env:SCOOP_GLOBAL
    $script:OriginalScoopNoInstall = $env:SCOOP_NOINSTALL

    $env:SCOOP = Join-Path $TestDrive 'scoop'
    $env:SCOOP_GLOBAL = Join-Path $TestDrive 'scoop-global'
    $env:SCOOP_NOINSTALL = 'true'

    # Load SUT
    $sut = (Split-Path -Leaf $PSCommandPath).Replace('.Tests.ps1', '.ps1')
    . ".\$sut"
}

AfterAll {
    if ($null -eq $script:OriginalScoop) {
        Remove-Item Env:SCOOP -ErrorAction SilentlyContinue
    } else {
        $env:SCOOP = $script:OriginalScoop
    }

    if ($null -eq $script:OriginalScoopGlobal) {
        Remove-Item Env:SCOOP_GLOBAL -ErrorAction SilentlyContinue
    } else {
        $env:SCOOP_GLOBAL = $script:OriginalScoopGlobal
    }

    if ($null -eq $script:OriginalScoopNoInstall) {
        Remove-Item Env:SCOOP_NOINSTALL -ErrorAction SilentlyContinue
    } else {
        $env:SCOOP_NOINSTALL = $script:OriginalScoopNoInstall
    }
}

Describe 'Get-Downloader' -Tag 'Proxy' {
    Context 'No proxy given via script parameter' {
        It 'Returns WebClient without proxy' {
            $NoProxy = $true
            Test-ValidateParameter
            (Get-Downloader).Proxy | Should -Be $null
        }
        It 'Returns WebClient without proxy although proxy is given' {
            $NoProxy = $true
            $Proxy = New-Object System.Uri('http://donotcare')
            Test-ValidateParameter
            (Get-Downloader).Proxy | Should -Be $null
        }
    }
    Context 'Proxy given via script parameter' {
        It 'Returns WebClient with proxy' {
            $ProxyString = 'http://some.proxy.with.port:8080'
            $Proxy = New-Object System.Uri($ProxyString)
            Test-ValidateParameter
            (Get-Downloader).Proxy.Address | Should -Be "$ProxyString/"
        }
    }
}

Describe 'Test-ValidateParameter' -Tag 'PathValidation' {
    It 'rejects invalid characters in <PathVariable>' -TestCases @(
        @{ PathVariable = 'SCOOP_DIR'; InvalidLeaf = 'invalid-root-with*asterisk' }
        @{ PathVariable = 'SCOOP_GLOBAL_DIR'; InvalidLeaf = 'invalid-global-with*asterisk' }
        @{ PathVariable = 'SCOOP_CACHE_DIR'; InvalidLeaf = 'invalid-cache-with*asterisk' }
    ) {
        param(
            [string] $PathVariable,
            [string] $InvalidLeaf
        )

        Mock Deny-Install {}

        $InvalidPath = Join-Path $TestDrive $InvalidLeaf

        Set-Variable -Name $PathVariable -Value $InvalidPath

        Test-ValidateParameter

        Should -Invoke Deny-Install -Times 1 -Exactly -ParameterFilter {
            $Message -like "*'$InvalidPath' is not a valid path*"
        }
    }

    It 'rejects when path <PathVariable> is a file' -TestCases @(
        @{ PathVariable = 'SCOOP_DIR'; InvalidLeaf = 'invalid-root-file.txt' }
        @{ PathVariable = 'SCOOP_GLOBAL_DIR'; InvalidLeaf = 'invalid-global-file.txt' }
        @{ PathVariable = 'SCOOP_CACHE_DIR'; InvalidLeaf = 'invalid-cache-file.txt' }
    ) {
        param(
            [string] $PathVariable,
            [string] $InvalidLeaf
        )

        Mock Deny-Install {}

        $InvalidPath = Join-Path $TestDrive $InvalidLeaf
        New-Item -Path $InvalidPath -ItemType File | Out-Null

        Set-Variable -Name $PathVariable -Value $InvalidPath

        Test-ValidateParameter

        Should -Invoke Deny-Install -Times 1 -Exactly -ParameterFilter {
            $Message -like "*'$InvalidPath' is a file*"
        }
    }

    It 'rejects when path <PathVariable> is not empty' -TestCases @(
        @{ PathVariable = 'SCOOP_DIR'; InvalidLeaf = 'invalid-root-nonempty' }
        @{ PathVariable = 'SCOOP_GLOBAL_DIR'; InvalidLeaf = 'invalid-global-nonempty' }
    ) {
        param(
            [string] $PathVariable,
            [string] $InvalidLeaf
        )

        Mock Deny-Install {}

        $InvalidPath = Join-Path $TestDrive $InvalidLeaf
        New-Item -Path $InvalidPath -ItemType Directory | Out-Null
        New-Item -Path (Join-Path $InvalidPath 'dummy.txt') -ItemType File | Out-Null

        Set-Variable -Name $PathVariable -Value $InvalidPath

        Test-ValidateParameter

        Should -Invoke Deny-Install -Times 1 -Exactly -ParameterFilter {
            $Message -like "*'$InvalidPath' exists and is not empty*"
        }
    }
}

Describe 'Test-CommandAvailable' -Tag 'CommandLine' {
    Context 'Command available' {
        It 'Returns $true' {
            Test-CommandAvailable -Command 'git' | Should -Be $true
        }
    }
    Context 'Command not available' {
        It 'Returns $false' {
            Test-CommandAvailable -Command 'notavailable' | Should -Be $false
        }
    }
}

Describe 'Get-InstallSource' -Tag 'Source' {
    BeforeAll {
        $script:SourceEnvNames = @('SCOOP_APP_REPO_ZIP', 'SCOOP_APP_REPO_GIT', 'SCOOP_MAIN_BUCKET_REPO_ZIP', 'SCOOP_MAIN_BUCKET_REPO_GIT')
        $script:OriginalSourceEnv = @{}
        foreach ($name in $script:SourceEnvNames) {
            $script:OriginalSourceEnv[$name] = [Environment]::GetEnvironmentVariable($name)
        }
    }

    BeforeEach {
        foreach ($name in $script:SourceEnvNames) {
            Remove-Item "Env:$name" -ErrorAction SilentlyContinue
        }
    }

    AfterAll {
        foreach ($name in $script:SourceEnvNames) {
            [Environment]::SetEnvironmentVariable($name, $script:OriginalSourceEnv[$name])
        }
    }

    It 'uses the GitHub repositories when no source is given' {
        # Act
        $source = Get-InstallSource

        # Assert
        $source.AppGit | Should -Be 'https://github.com/ScoopInstaller/Scoop.git'
        $source.AppZip | Should -Be 'https://github.com/ScoopInstaller/Scoop/archive/master.zip'
        $source.MainBucketGit | Should -Be 'https://github.com/ScoopInstaller/Main.git'
        $source.MainBucketZip | Should -Be 'https://github.com/ScoopInstaller/Main/archive/master.zip'
    }

    It 'uses only the given zip for Scoop and keeps the default main bucket' {
        # Arrange
        $ScoopAppRepoZip = '\\server\share\scoop.zip'

        # Act
        $source = Get-InstallSource

        # Assert
        $source.AppZip | Should -Be '\\server\share\scoop.zip'
        $source.AppGit | Should -BeNullOrEmpty
        $source.MainBucketGit | Should -Be 'https://github.com/ScoopInstaller/Main.git'
        $source.MainBucketZip | Should -Be 'https://github.com/ScoopInstaller/Main/archive/master.zip'
    }

    It 'uses only the given git repository for the main bucket and keeps the default Scoop' {
        # Arrange
        $ScoopMainBucketRepoGit = 'https://example.com/main.git'

        # Act
        $source = Get-InstallSource

        # Assert
        $source.MainBucketGit | Should -Be 'https://example.com/main.git'
        $source.MainBucketZip | Should -BeNullOrEmpty
        $source.AppGit | Should -Be 'https://github.com/ScoopInstaller/Scoop.git'
    }

    It 'reads the sources from environment variables' {
        # Arrange
        $env:SCOOP_APP_REPO_GIT = 'https://example.com/scoop.git'
        $env:SCOOP_APP_REPO_ZIP = 'https://example.com/scoop.zip'
        $env:SCOOP_MAIN_BUCKET_REPO_GIT = 'https://example.com/main.git'
        $env:SCOOP_MAIN_BUCKET_REPO_ZIP = 'https://example.com/main.zip'

        # Act
        $source = Get-InstallSource

        # Assert
        $source.AppGit | Should -Be 'https://example.com/scoop.git'
        $source.AppZip | Should -Be 'https://example.com/scoop.zip'
        $source.MainBucketGit | Should -Be 'https://example.com/main.git'
        $source.MainBucketZip | Should -Be 'https://example.com/main.zip'
    }

    It 'prefers a parameter over the environment variable' {
        # Arrange
        $env:SCOOP_APP_REPO_ZIP = 'https://example.com/from-env.zip'
        $ScoopAppRepoZip = 'https://example.com/from-param.zip'

        # Act
        $source = Get-InstallSource

        # Assert
        $source.AppZip | Should -Be 'https://example.com/from-param.zip'
    }

    It 'installs no main bucket when -NoMainBucket is given' {
        # Arrange
        $NoMainBucket = $true
        $ScoopMainBucketRepoZip = 'https://example.com/main.zip'

        # Act
        $source = Get-InstallSource

        # Assert
        $source.MainBucketGit | Should -BeNullOrEmpty
        $source.MainBucketZip | Should -BeNullOrEmpty
    }
}

Describe 'Add-Config' -Tag 'Config' {
    BeforeEach {
        $SCOOP_CONFIG_FILE = Join-Path $TestDrive "$(New-Guid)\config.json"
        # Built from code points: Windows PowerShell reads this file with the ANSI code page
        $nonAsciiPath = "C:\$([char]0x7528)$([char]0x6237)\scoop.git"
    }

    It 'keeps non-ASCII characters of a value, so Scoop can read the path back' {
        # Arrange: the path is set in BeforeEach

        # Act
        Add-Config -Name 'scoop_repo' -Value $nonAsciiPath | Out-Null

        # Assert
        $config = [System.IO.File]::ReadAllText($SCOOP_CONFIG_FILE) | ConvertFrom-Json
        $config.scoop_repo | Should -BeExactly $nonAsciiPath
    }

    It 'keeps non-ASCII characters of the existing config when it adds another value' {
        # Arrange
        New-Item -Type Directory (Split-Path $SCOOP_CONFIG_FILE) | Out-Null
        $existing = ConvertTo-Json @{ root_path = $nonAsciiPath }
        [System.IO.File]::WriteAllText($SCOOP_CONFIG_FILE, $existing)

        # Act
        Add-Config -Name 'scoop_repo' -Value 'https://git.example.com/scoop.git' | Out-Null

        # Assert
        $config = [System.IO.File]::ReadAllText($SCOOP_CONFIG_FILE) | ConvertFrom-Json
        $config.root_path | Should -BeExactly $nonAsciiPath
        $config.scoop_repo | Should -BeExactly 'https://git.example.com/scoop.git'
    }
}

Describe 'Add-SourceConfig' -Tag 'Source' {
    BeforeEach {
        Mock Add-Config {}
    }

    It 'saves a custom Scoop git source as scoop_repo, so updates keep using it' {
        # Arrange
        $source = @{ AppGit = 'https://git.example.com/mirror/scoop.git'; AppZip = $null }

        # Act
        Add-SourceConfig -Source $source

        # Assert
        Should -Invoke Add-Config -Times 1 -Exactly -ParameterFilter {
            $Name -eq 'scoop_repo' -and $Value -eq 'https://git.example.com/mirror/scoop.git'
        }
    }

    It 'saves the branch of the clone as scoop_branch, so updates stay on it' {
        # Arrange
        $SCOOP_APP_DIR = Join-Path $TestDrive 'branch-clone'
        git init -q $SCOOP_APP_DIR
        git -C $SCOOP_APP_DIR symbolic-ref HEAD refs/heads/trunk
        $source = @{ AppGit = 'https://git.example.com/mirror/scoop.git'; AppZip = $null }

        # Act
        Add-SourceConfig -Source $source

        # Assert
        Should -Invoke Add-Config -Times 1 -Exactly -ParameterFilter {
            $Name -eq 'scoop_branch' -and $Value -eq 'trunk'
        }
    }

    It 'saves no scoop_branch when the zip replaced a failed clone' {
        # Arrange
        $SCOOP_APP_DIR = Join-Path $TestDrive 'branch-zip'
        New-Item -Path $SCOOP_APP_DIR -ItemType Directory | Out-Null
        $source = @{ AppGit = 'https://git.example.com/mirror/scoop.git'; AppZip = '\\server\share\scoop.zip' }

        # Act
        Add-SourceConfig -Source $source

        # Assert
        Should -Invoke Add-Config -Times 0 -ParameterFilter { $Name -eq 'scoop_branch' }
    }

    It 'saves nothing for the default GitHub source' {
        # Arrange
        $source = Get-InstallSource

        # Act
        Add-SourceConfig -Source $source

        # Assert
        Should -Invoke Add-Config -Times 0
    }

    It 'saves nothing when Scoop comes only from a zip archive' {
        # Arrange
        $source = @{ AppGit = $null; AppZip = '\\server\share\scoop.zip' }

        # Act
        Add-SourceConfig -Source $source

        # Assert
        Should -Invoke Add-Config -Times 0
    }
}

Describe 'Import-Repository' -Tag 'Source' {
    BeforeAll {
        function Export-TestZip {
            param(
                [String] $Name,
                [String] $RootFolder
            )
            $content = Join-Path $TestDrive "$Name-content"
            $files = if ($RootFolder) { Join-Path $content $RootFolder } else { $content }
            New-Item -Path $files -ItemType Directory -Force | Out-Null
            Set-Content -Path (Join-Path $files 'core.ps1') -Value 'content'
            $zip = Join-Path $TestDrive "$Name.zip"
            Compress-Archive -Path "$content\*" -DestinationPath $zip -Force
            return $zip
        }
    }

    It 'installs the files of a GitHub archive without its top folder' {
        # Arrange
        $zip = Export-TestZip -Name 'github' -RootFolder 'Scoop-master'
        $destination = Join-Path $TestDrive 'github-dest'

        # Act
        Import-Repository -ZipSource $zip -Destination $destination

        # Assert
        Join-Path $destination 'core.ps1' | Should -Exist
        Join-Path $destination 'Scoop-master' | Should -Not -Exist
    }

    It 'installs the files of an archive that has no top folder' {
        # Arrange
        $zip = Export-TestZip -Name 'flat'
        $destination = Join-Path $TestDrive 'flat-dest'

        # Act
        Import-Repository -ZipSource $zip -Destination $destination

        # Assert
        Join-Path $destination 'core.ps1' | Should -Exist
    }

    It 'keeps the bucket folder of an archive that contains nothing else' {
        # Arrange
        $zip = Export-TestZip -Name 'bucket-only' -RootFolder 'bucket'
        $destination = Join-Path $TestDrive 'bucket-only-dest'

        # Act
        Import-Repository -ZipSource $zip -Destination $destination

        # Assert
        Join-Path $destination 'bucket\core.ps1' | Should -Exist
    }

    It 'leaves no temporary files in the destination' {
        # Arrange
        $zip = Export-TestZip -Name 'clean' -RootFolder 'Main-master'
        $destination = Join-Path $TestDrive 'clean-dest'

        # Act
        Import-Repository -ZipSource $zip -Destination $destination

        # Assert
        (Get-ChildItem -Path $destination -Force).Name | Should -Be @('core.ps1')
    }

    It 'falls back to the zip when cloning fails' {
        # Arrange
        $zip = Export-TestZip -Name 'fallback' -RootFolder 'Scoop-master'
        $destination = Join-Path $TestDrive 'fallback-dest'
        Mock Write-Warning {}

        # Act
        Import-Repository -GitUrl (Join-Path $TestDrive 'missing.git') -ZipSource $zip -Destination $destination

        # Assert
        Join-Path $destination 'core.ps1' | Should -Exist
        Join-Path $destination '.git' | Should -Not -Exist
    }

    It 'clones the git repository when git is available' {
        # Arrange
        $repo = Join-Path $TestDrive 'origin-repo'
        New-Item -Path $repo -ItemType Directory | Out-Null
        Set-Content -Path (Join-Path $repo 'core.ps1') -Value 'content'
        git -C $repo init -q
        git -C $repo add core.ps1
        git -C $repo -c user.name=test -c user.email=test@example.com commit -q -m init
        $destination = Join-Path $TestDrive 'clone-dest'

        # Act
        Import-Repository -GitUrl $repo -Destination $destination

        # Assert
        Join-Path $destination '.git' | Should -Exist
        Join-Path $destination 'core.ps1' | Should -Exist
    }

    It 'aborts when cloning fails and no zip is given' {
        # Arrange
        $destination = Join-Path $TestDrive 'abort-dest'
        Mock Write-Warning {}
        Mock Deny-Install {}

        # Act
        Import-Repository -GitUrl (Join-Path $TestDrive 'missing.git') -Destination $destination

        # Assert
        Should -Invoke Deny-Install -Times 1 -Exactly
    }
}
