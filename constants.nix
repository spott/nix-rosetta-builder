rec {
  name = "rosetta-builder"; # update `darwinGroup` if adding or removing special characters
  linuxHostName = name; # no prefix because it's user visible (on prompt when `ssh`d in)
  linuxUser = "builder"; # follow linux-builder/darwin-builder precedent

  sshKeyType = "ed25519";
  sshHostPrivateKeyFileName = "ssh_host_${sshKeyType}_key";
  sshHostPublicKeyFileName = "${sshHostPrivateKeyFileName}.pub";
  sshUserPrivateKeyFileName = "ssh_user_${sshKeyType}_key";
  sshUserPublicKeyFileName = "${sshUserPrivateKeyFileName}.pub";

  # Host-side directory shared into the VM over virtiofs, carrying the sshd host
  # key and the builder's authorized key.  Must stay in sync with `vmYaml.mounts`
  # in module.nix -- the tag below is derived from this exact path.
  linuxSshdKeysDirName = "linux-sshd-keys";
  workingDirPath = "/var/lib/${name}";
  sshdKeysDirHostPath = "${workingDirPath}/${linuxSshdKeysDirName}";

  # lima >= 2.0 derives virtiofs tags by hashing the mount, in `limayaml.MountTag`:
  #   "lima-" + hex(sha256(location + ":" + mountPoint))[0:16]
  # lima < 2.0 used a positional tag instead (`fmt.Sprintf("mount%d", i)`), so this
  # was previously hardcoded to "mount0".  With an unset `mountPoint`, lima defaults
  # it to `location`, so both halves of the hash are the same path.
  #
  # Getting this wrong fails silently and confusingly: the guest's `mount -t virtiofs`
  # fails, the oneshot key-install unit fails, sshd never starts (it has `hostKeys = []`
  # and depends on that unit), and the host agent just polls port 22 until the VM
  # idle-poweroffs.  Nothing in the host log names the tag.
  sshdKeysVirtiofsTag =
    "lima-"
    + builtins.substring 0 16 (
      builtins.hashString "sha256" "${sshdKeysDirHostPath}:${sshdKeysDirHostPath}"
    );
}
