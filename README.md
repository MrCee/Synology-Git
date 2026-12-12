# Synology-Git

Install the Git command on Synology DSM so you can clone repositories. Run this from an SSH session as a DSM administrator.

```bash
export PATH="$PATH:/usr/local/bin"
curl -fsSL https://raw.githubusercontent.com/MrCee/Synology-Git/refs/heads/main/install-synology-git.sh | bash
git --version
```

If Git already works, the helper exits straight away. Otherwise, it tries the SynoCommunity Git package through DSM's package catalogue and shows any errors from DSM. If the catalogue is unavailable, it downloads a checksum-verified package from SynoCommunity for supported Intel, AMD and ARM64 models running DSM 7.1 or a later DSM 7 release.

If your model has no matching download, install Git through **Package Center**. You can also use **Manual Install** with the matching package from the [SynoCommunity Git downloads](https://synocommunity.com/package/git). Open a fresh SSH session and check that `git --version` works before continuing.

For Homebrew setup, see [Synology-Homebrew](https://github.com/MrCee/Synology-Homebrew#readme).
